-- =============================================================================
-- todos 스키마 + RLS
--
-- 적용 방법은 supabase/README.md 참고.
-- 이 스크립트는 여러 번 실행해도 안전하도록(idempotent) 작성했다.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 1. 테이블
-- -----------------------------------------------------------------------------

create table if not exists public.todos (
  id uuid primary key default gen_random_uuid(),

  -- 소유자. auth.users가 삭제되면 이 사용자의 할 일도 함께 지운다.
  -- default auth.uid() 덕분에 클라이언트는 insert 시 user_id를 보내지 않아도 된다.
  -- (보내더라도 아래 insert 정책의 with check가 남의 id를 막는다.)
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,

  title text not null,
  is_done boolean not null default false,
  due_date timestamptz,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  -- 공백만 있는 제목과 과도하게 긴 제목을 DB 레벨에서 차단한다.
  constraint todos_title_not_blank check (length(btrim(title)) > 0),
  constraint todos_title_max_length check (length(title) <= 500)
);

-- 목록 화면의 기본 쿼리가 "내 할 일을 최신순으로"이므로 그 형태에 맞춘 복합 인덱스.
create index if not exists todos_user_id_created_at_idx
  on public.todos (user_id, created_at desc);


-- -----------------------------------------------------------------------------
-- 2. updated_at 자동 갱신 트리거
-- -----------------------------------------------------------------------------

-- search_path를 비워 함수 안에서 참조가 탈취되는 것을 막는다
-- (Supabase 데이터베이스 린터 권장 사항).
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists todos_set_updated_at on public.todos;

-- 실제로 값이 바뀐 UPDATE에서만 동작시킨다.
-- 같은 값으로 덮어쓰는 요청 때문에 updated_at이 흔들리지 않게 한다.
create trigger todos_set_updated_at
  before update on public.todos
  for each row
  when (old.* is distinct from new.*)
  execute function public.set_updated_at();


-- -----------------------------------------------------------------------------
-- 3. RLS
--
-- 이 블록이 이 파일의 핵심이다. RLS 없이 이 테이블을 쓰는 경로는 없다.
-- 정책이 하나라도 빠지면 해당 동작은 전면 거부된다(기본 거부).
-- -----------------------------------------------------------------------------

alter table public.todos enable row level security;

-- 테이블 권한 자체는 로그인한 사용자에게만 준다.
-- anon은 정책이 없어 어차피 아무 행도 못 보지만, 권한 단계에서 한 번 더 막는다.
revoke all on public.todos from anon;
grant select, insert, update, delete on public.todos to authenticated;

-- 아래 정책에서 auth.uid()를 (select auth.uid())로 감싼 이유:
-- 그냥 auth.uid()로 쓰면 행마다 함수가 호출된다. select로 감싸면 플래너가
-- InitPlan으로 한 번만 평가해 목록 조회가 눈에 띄게 빨라진다.
-- 의미는 `auth.uid() = user_id`와 완전히 동일하다.

drop policy if exists "본인 할 일만 조회" on public.todos;
create policy "본인 할 일만 조회"
  on public.todos
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "본인 명의로만 추가" on public.todos;
create policy "본인 명의로만 추가"
  on public.todos
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

-- update 정책의 두 식은 검사 시점이 다르다.
--   using      → 어떤 "기존" 행을 수정 대상으로 삼을 수 있는가
--   with check → 수정 "이후"의 행이 어떤 모습이어야 하는가
--
-- with check를 아예 생략하면 Postgres가 using 식을 신규 행 검사에 그대로 재사용하므로
-- 그것만으로도 안전하다. 실제로 위험한 건 with check를 true 같은 느슨한 식으로 두는 경우다.
-- 그러면 `update todos set user_id = '<남의 id>'` 한 줄로 행 소유권이 넘어간다.
-- 의도를 코드에 드러내려고 두 식을 모두 명시한다.
drop policy if exists "본인 할 일만 수정" on public.todos;
create policy "본인 할 일만 수정"
  on public.todos
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "본인 할 일만 삭제" on public.todos;
create policy "본인 할 일만 삭제"
  on public.todos
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);
