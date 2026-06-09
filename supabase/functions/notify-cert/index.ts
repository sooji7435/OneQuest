import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as jose from "https://deno.land/x/jose@v4.15.4/index.ts";

const APNS_HOST = "https://api.push.apple.com"; // 테스트: api.sandbox.push.apple.com

Deno.serve(async (req) => {
  try {
    const { crewId, certifierNickname, excludeUserId } = await req.json();

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 크루원 device_token 조회 (인증한 본인 제외)
    const { data: members } = await supabase
      .from("crew_members")
      .select("user_id, users(device_token)")
      .eq("crew_id", crewId)
      .neq("user_id", excludeUserId);

    const tokens: string[] = (members ?? [])
      .map((m: any) => m.users?.device_token)
      .filter(Boolean);

    if (tokens.length === 0) {
      return new Response(JSON.stringify({ ok: true, sent: 0 }), {
        headers: { "Content-Type": "application/json" },
      });
    }

    // APNs JWT 생성
    const privateKeyPem = Deno.env.get("APNS_PRIVATE_KEY")!;
    const keyId         = Deno.env.get("APNS_KEY_ID")!;
    const teamId        = Deno.env.get("APNS_TEAM_ID")!;
    const bundleId      = Deno.env.get("APNS_BUNDLE_ID")!;

    const privateKey = await jose.importPKCS8(privateKeyPem, "ES256");
    const jwtToken   = await new jose.SignJWT({})
      .setProtectedHeader({ alg: "ES256", kid: keyId })
      .setIssuedAt()
      .setIssuer(teamId)
      .sign(privateKey);

    // 각 기기에 APNs 푸시 발송
    const results = await Promise.allSettled(
      tokens.map((deviceToken) =>
        fetch(`${APNS_HOST}/3/device/${deviceToken}`, {
          method: "POST",
          headers: {
            authorization:    `bearer ${jwtToken}`,
            "apns-topic":     bundleId,
            "apns-push-type": "alert",
            "content-type":   "application/json",
          },
          body: JSON.stringify({
            aps: {
              alert: {
                title: `🏃 ${certifierNickname}님이 완료!`,
                body:  "퀘스트를 인증했어요. 여러분도 도전해보세요!",
              },
              sound: "default",
            },
          }),
        })
      )
    );

    const sent = results.filter((r) => r.status === "fulfilled").length;
    return new Response(JSON.stringify({ ok: true, sent }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
