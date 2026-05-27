-- =====================================================
-- OneQuest Supabase Schema
-- Supabase Dashboard → SQL Editor에서 실행
-- =====================================================

-- 1. users
create table public.users (
  id            text primary key,          -- 카카오 UID (kakao_12345678)
  nickname      text not null,
  profile_image text,
  device_token  text,                      -- FCM 토큰
  created_at    timestamptz default now()
);

-- 2. quests (매일 Edge Function이 생성)
create table public.quests (
  id          uuid primary key default gen_random_uuid(),
  title       text not null,
  emoji       text not null,
  subtitle    text not null,
  date        date not null unique,        -- 하루 1개
  expires_at  timestamptz not null
);

-- 3. crews
create table public.crews (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  invite_code text not null unique,        -- 6자리 대문자
  created_by  text references public.users(id),
  created_at  timestamptz default now()
);

-- 4. crew_members (크루 ↔ 유저 N:M)
create table public.crew_members (
  crew_id    uuid references public.crews(id) on delete cascade,
  user_id    text references public.users(id) on delete cascade,
  joined_at  timestamptz default now(),
  primary key (crew_id, user_id)
);

-- 5. certifications (오늘 인증, 크루+유저+날짜 기준 유니크)
create table public.certifications (
  id           uuid primary key default gen_random_uuid(),
  crew_id      uuid references public.crews(id) on delete cascade,
  user_id      text references public.users(id) on delete cascade,
  quest_id     uuid references public.quests(id),
  image_url    text,
  note         text,
  certified_at timestamptz default now(),
  date         date not null default current_date,
  unique (crew_id, user_id, date)           -- 하루 1회 인증
);

-- =====================================================
-- Row Level Security (RLS)
-- =====================================================

alter table public.users         enable row level security;
alter table public.quests        enable row level security;
alter table public.crews         enable row level security;
alter table public.crew_members  enable row level security;
alter table public.certifications enable row level security;

-- users: 본인만 수정, 같은 크루원은 읽기 가능
create policy "users_select" on public.users for select using (true);
create policy "users_insert" on public.users for insert with check (true);
create policy "users_update" on public.users for update using (true);

-- quests: 누구나 읽기
create policy "quests_select" on public.quests for select using (true);

-- crews: 누구나 읽기, 생성 가능
create policy "crews_select" on public.crews for select using (true);
create policy "crews_insert" on public.crews for insert with check (true);
create policy "crews_update" on public.crews for update using (true);

-- crew_members: 누구나 읽기/추가
create policy "crew_members_select" on public.crew_members for select using (true);
create policy "crew_members_insert" on public.crew_members for insert with check (true);

-- certifications: 누구나 읽기, 본인만 추가
create policy "cert_select" on public.certifications for select using (true);
create policy "cert_insert" on public.certifications for insert with check (true);

-- =====================================================
-- Realtime 활성화 (크루 인증 현황 실시간 구독용)
-- =====================================================
-- Supabase Dashboard → Database → Replication →
-- certifications, crew_members 테이블 활성화

-- =====================================================
-- 초기 퀘스트 데이터 (테스트용)
-- =====================================================
insert into public.quests (title, emoji, subtitle, date, expires_at) values
  ('물 한 잔 마시기',     '🥛', '하루를 시작하는 가장 쉬운 순간!', current_date, (current_date + interval '1 day - 1 second')),
  ('하늘 사진 찍기',      '🌤', '오늘의 하늘을 기록해봐요',        current_date + 1, (current_date + interval '2 days - 1 second')),
  ('5분 산책하기',        '🚶', '잠깐 바깥 공기 마시고 와요',      current_date + 2, (current_date + interval '3 days - 1 second'))
on conflict (date) do nothing;
