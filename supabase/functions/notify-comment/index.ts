import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as jose from "https://deno.land/x/jose@v4.15.4/index.ts";

const APNS_HOST = "https://api.push.apple.com";

Deno.serve(async (req) => {
  try {
    const { certOwnerUserId, commenterNickname, commenterId } = await req.json();

    // 자기 사진에 본인이 댓글 달면 알림 없음
    if (certOwnerUserId === commenterId) {
      return new Response(JSON.stringify({ ok: true, sent: 0 }), {
        headers: { "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    const { data: owner } = await supabase
      .from("users")
      .select("device_token")
      .eq("id", certOwnerUserId)
      .single();

    const deviceToken = owner?.device_token;
    if (!deviceToken) {
      return new Response(JSON.stringify({ ok: true, sent: 0 }), {
        headers: { "Content-Type": "application/json" },
      });
    }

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

    const res = await fetch(`${APNS_HOST}/3/device/${deviceToken}`, {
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
            title: `💬 ${commenterNickname}님이 댓글을 달았어요`,
            body:  "내 인증 사진을 확인해보세요!",
          },
          sound: "default",
        },
      }),
    });

    return new Response(JSON.stringify({ ok: true, sent: res.ok ? 1 : 0 }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
