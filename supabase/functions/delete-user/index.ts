import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
      });
    }

    // 토큰으로 auth UUID 확인
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!
    );
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser(
      authHeader.replace("Bearer ", "")
    );
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Invalid token" }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
      });
    }

    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 1. 인증 사진 경로 수집 (삭제 전에 먼저 조회)
    const { data: certs } = await supabaseAdmin
      .from("certifications")
      .select("image_url")
      .eq("user_id", user.id)
      .not("image_url", "is", null);

    // 2. Storage에서 인증 사진 삭제
    if (certs && certs.length > 0) {
      const certPaths = certs
        .map((c: { image_url: string | null }) => {
          if (!c.image_url) return null;
          const match = c.image_url.match(/\/certifications\/(.+)$/);
          return match ? decodeURIComponent(match[1]) : null;
        })
        .filter((p): p is string => p !== null);

      if (certPaths.length > 0) {
        await supabaseAdmin.storage.from("certifications").remove(certPaths);
      }
    }

    // 3. Storage에서 프로필 사진 삭제
    await supabaseAdmin.storage.from("profiles").remove([`${user.id}/avatar.jpg`]);

    // 4. public.users 삭제 → FK CASCADE로 연관 DB 데이터 자동 삭제
    await supabaseAdmin.from("users").delete().eq("id", user.id).throwOnError();

    // 5. auth 계정 완전 삭제
    const { error } = await supabaseAdmin.auth.admin.deleteUser(user.id);
    if (error) throw error;

    return new Response(JSON.stringify({ ok: true }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
