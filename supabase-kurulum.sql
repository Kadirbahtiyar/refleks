-- Refleks Partisi: çevrim içi skor tablosu kurulumu
-- Supabase > SQL Editor > New query içine yapıştırıp "Run" deyin.

create table if not exists public.scores (
  id          bigint generated always as identity primary key,
  name        text    not null check (char_length(btrim(name)) between 1 and 14),
  mode        text    not null check (mode in ('classic','fake','chaos','aim','audio','mix')),
  tries       int     not null check (tries in (3,5,10)),
  avg_ms      int     not null check (avg_ms between 80 and 5000),
  best_ms     int     check (best_ms is null or best_ms between 80 and 5000),
  errors      int     not null default 0 check (errors between 0 and 10),
  party       boolean not null default false,
  created_at  timestamptz not null default now()
);

alter table public.scores enable row level security;

-- Herkes okuyabilir, herkes yeni skor ekleyebilir; kimse silemez/değiştiremez.
drop policy if exists "herkes okur" on public.scores;
create policy "herkes okur" on public.scores for select to anon, authenticated using (true);
drop policy if exists "herkes ekler" on public.scores;
create policy "herkes ekler" on public.scores for insert to anon, authenticated with check (true);

-- Her oyuncunun her mod + deneme sayısı için en iyi ortalaması
create or replace view public.leaderboard with (security_invoker = true) as
select distinct on (lower(btrim(name)), mode, tries)
       btrim(name) as name, mode, tries, avg_ms, best_ms, created_at,
       count(*) over (partition by lower(btrim(name)), mode, tries) as games
from public.scores
order by lower(btrim(name)), mode, tries, avg_ms asc, created_at asc;

grant select on public.leaderboard to anon, authenticated;

-- Yeni Supabase projelerinde tablo izinleri otomatik verilmiyor:
grant select, insert on public.scores to anon, authenticated;

-- Ses ve Nişan modları eklendiğinde (mevcut kurulumu güncellemek için):
alter table public.scores drop constraint if exists scores_mode_check;
alter table public.scores add constraint scores_mode_check check (mode in ('classic','fake','chaos','aim','audio','mix'));
