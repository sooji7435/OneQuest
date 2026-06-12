import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    // Authorization 헤더에서 사용자 토큰 추출
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
      });
    }

    const token = authHeader.replace("Bearer ", "");

    // anon key로 토큰 검증하여 uid 확인
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!
    );
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser(token);
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Invalid token" }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
      });
    }

    const authUid = user.id; // Supabase auth UUID (auth.admin.deleteUser용)

    // Swift에서 전달한 public.users.id (kakao_XXXXXXXXXX 형식)
    const { userId } = await req.json();
    if (!userId) {
      return new Response(JSON.stringify({ error: "userId required" }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }

    // service_role key로 데이터 및 auth 계정 삭제
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 내가 만든 크루 조회
    const { data: myCrews } = await supabaseAdmin
      .from("crews")
      .select("id")
      .eq("created_by", userId);

    if (myCrews && myCrews.length > 0) {
      const myCrewIds = myCrews.map((c: any) => c.id);
      // 크루장인 크루의 인증 기록, 멤버, 크루 모두 삭제
      await supabaseAdmin.from("certifications").delete().in("crew_id", myCrewIds).throwOnError();
      await supabaseAdmin.from("crew_members").delete().in("crew_id", myCrewIds).throwOnError();
      await supabaseAdmin.from("crews").delete().in("id", myCrewIds).throwOnError();
    }

    // 크루원으로 가입한 크루에서만 탈퇴
    await supabaseAdmin.from("crew_members").delete().eq("user_id", userId).throwOnError();

    await supabaseAdmin.from("comments").delete().eq("user_id", userId).throwOnError();
    await supabaseAdmin.from("certifications").delete().eq("user_id", userId).throwOnError();
    await supabaseAdmin.from("custom_quests").delete().eq("user_id", userId).throwOnError();
    await supabaseAdmin.from("users").delete().eq("id", userId).throwOnError();

    // auth 계정 완전 삭제
    const { error: deleteError } = await supabaseAdmin.auth.admin.deleteUser(authUid);
    if (deleteError) throw deleteError;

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
