// supabase/functions/create-daily-quest/index.ts
// 배포: supabase functions deploy create-daily-quest
// 스케줄: Supabase Dashboard → Edge Functions → Schedules → "0 0 * * *" (매일 자정 UTC = KST 09:00)
// KST 자정 기준이면 "0 15 * * *" (UTC 15:00 = KST 00:00)

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const QUESTS = [
  { title: "물 한 잔 마시기",       emoji: "🥛", subtitle: "하루를 시작하는 가장 쉬운 순간!" },
  { title: "하늘 사진 찍기",        emoji: "🌤", subtitle: "오늘의 하늘을 기록해봐요" },
  { title: "5분 산책하기",          emoji: "🚶", subtitle: "잠깐 바깥 공기 마시고 와요" },
  { title: "편의점 새 간식 먹기",   emoji: "🍡", subtitle: "오늘의 발견을 공유해요" },
  { title: "창문 열기",             emoji: "🪟", subtitle: "환기 한 번 해줘요" },
  { title: "부모님께 연락하기",     emoji: "📞", subtitle: "짧은 안부 인사도 충분해요" },
  { title: "웃긴 거 하나 발견하기", emoji: "😂", subtitle: "오늘 뭔가 웃긴 거 있었나요?" },
  { title: "스트레칭 5분",          emoji: "🧘", subtitle: "몸 좀 풀어줘요" },
  { title: "새로운 음악 한 곡 듣기", emoji: "🎵", subtitle: "오늘의 발견을 공유해요" },
  { title: "감사한 일 하나 떠올리기", emoji: "🙏", subtitle: "작은 것도 괜찮아요" },
];

Deno.serve(async () => {
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );

  // KST 기준 오늘 날짜
  const kstNow  = new Date(Date.now() + 9 * 60 * 60 * 1000);
  const today   = kstNow.toISOString().slice(0, 10);

  // 이미 있으면 skip
  const { data: existing } = await supabase
    .from("quests")
    .select("id")
    .eq("date", today)
    .single();

  if (existing) {
    return new Response(JSON.stringify({ message: "이미 오늘 퀘스트 있음" }), { status: 200 });
  }

  // 랜덤 퀘스트 선택
  const q = QUESTS[Math.floor(Math.random() * QUESTS.length)];

  // KST 오늘 23:59:59
  const expiresAt = new Date(kstNow);
  expiresAt.setHours(23, 59, 59, 999);
  const expiresAtUTC = new Date(expiresAt.getTime() - 9 * 60 * 60 * 1000);

  const { error } = await supabase.from("quests").insert({
    ...q,
    date:       today,
    expires_at: expiresAtUTC.toISOString(),
  });

  if (error) return new Response(JSON.stringify({ error }), { status: 500 });

  return new Response(JSON.stringify({ message: `생성 완료: ${q.title}` }), { status: 200 });
});
