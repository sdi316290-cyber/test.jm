-- =============================================================================
-- RLS 정책 검증
--
-- "다른 사용자의 할 일에 손댈 수 없다"를 실제로 뚫어보면서 확인한다.
-- 실패하면 exception을 던지고 스크립트가 즉시 멈춘다.
--
-- 실행 방법은 supabase/README.md 참고.
-- =============================================================================

\set ON_ERROR_STOP on

-- 테스트용 사용자 둘. 실제 Supabase에서는 Auth가 만들어 준다.
insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.com'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.com')
on conflict (id) do nothing;

truncate public.todos;

\echo '--- 0. 구조 확인'

do $$
begin
  if not (select relrowsecurity from pg_class where oid = 'public.todos'::regclass) then
    raise exception 'FAIL: todos 테이블에 RLS가 켜져 있지 않다';
  end if;

  if (select count(*) from pg_policies where schemaname = 'public' and tablename = 'todos') <> 4 then
    raise exception 'FAIL: 정책이 4개가 아니다 (현재 %)',
      (select count(*) from pg_policies where schemaname = 'public' and tablename = 'todos');
  end if;

  -- select / insert / update / delete 가 하나씩 다 있어야 한다
  if (select count(distinct cmd) from pg_policies
      where schemaname = 'public' and tablename = 'todos') <> 4 then
    raise exception 'FAIL: select/insert/update/delete 정책이 모두 있지는 않다';
  end if;

  if not exists (
    select from pg_indexes
    where schemaname = 'public' and tablename = 'todos'
      and indexdef ilike '%user_id%created_at desc%'
  ) then
    raise exception 'FAIL: (user_id, created_at desc) 인덱스가 없다';
  end if;
end
$$;

\echo '    OK: RLS 활성화, 정책 4종, 복합 인덱스 확인'


\echo '--- 1. Alice가 자기 할 일을 추가한다'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111"}';

-- user_id를 안 보내도 default auth.uid()가 채운다
insert into public.todos (title) values ('Alice 우유 사기');
insert into public.todos (title, due_date) values ('Alice 보고서', now() + interval '1 day');

do $$
begin
  if (select count(*) from public.todos) <> 2 then
    raise exception 'FAIL: Alice가 자기 할 일 2건을 못 본다 (%)', (select count(*) from public.todos);
  end if;
  if exists (select from public.todos where user_id <> auth.uid()) then
    raise exception 'FAIL: user_id가 Alice로 안 채워졌다';
  end if;
end
$$;
commit;

\echo '    OK: 추가되고, user_id가 자동으로 본인으로 채워진다'


\echo '--- 2. Bob은 Alice의 할 일을 조회/수정/삭제할 수 없다'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222"}';

do $$
declare
  affected int;
begin
  -- 조회
  if (select count(*) from public.todos) <> 0 then
    raise exception 'FAIL: Bob에게 Alice의 할 일이 보인다 (%)', (select count(*) from public.todos);
  end if;

  -- 수정
  update public.todos set title = '탈취됨', is_done = true;
  get diagnostics affected = row_count;
  if affected <> 0 then
    raise exception 'FAIL: Bob이 Alice의 할 일 %건을 수정했다', affected;
  end if;

  -- 삭제
  delete from public.todos;
  get diagnostics affected = row_count;
  if affected <> 0 then
    raise exception 'FAIL: Bob이 Alice의 할 일 %건을 삭제했다', affected;
  end if;
end
$$;
commit;

\echo '    OK: 조회 0건, 수정 0건, 삭제 0건 — 남의 행은 존재 자체가 안 보인다'


\echo '--- 3. 남의 명의로 추가할 수 없다 (insert with check)'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222"}';

do $$
begin
  begin
    insert into public.todos (user_id, title)
    values ('11111111-1111-1111-1111-111111111111', 'Bob이 Alice 명의로 심은 할 일');
    raise exception 'FAIL: Bob이 Alice 명의로 추가하는 데 성공했다';
  exception
    when insufficient_privilege then
      null;  -- 기대한 대로 정책이 막았다
  end;
end
$$;
commit;

\echo '    OK: 정책 위반으로 거부됨'


\echo '--- 4. 내 할 일의 소유권을 남에게 넘길 수 없다 (update with check)'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111"}';

-- 여기서 where 절을 쓰면 안 된다.
--
-- where가 컬럼 값을 읽어야 하면 Postgres는 select 정책을 함께 적용하고,
-- 그 결과 신규 행도 select 정책을 통과해야 한다. 그러면 update 정책의
-- with check가 true로 망가져 있어도 select 정책이 대신 막아버려서
-- 이 테스트가 구멍을 놓친다 (실제로 그렇게 놓쳤었다).
-- where 없이 전체를 대상으로 해야 update의 with check만 시험할 수 있다.
do $$
begin
  begin
    update public.todos
      set user_id = '22222222-2222-2222-2222-222222222222';
    raise exception 'FAIL: Alice가 자기 행을 Bob에게 넘기는 데 성공했다';
  exception
    when insufficient_privilege then
      null;
  end;
end
$$;
commit;

\echo '    OK: with check가 소유권 이전을 막는다'


\echo '--- 5. 로그인하지 않은 anon은 아무것도 못 한다'

begin;
set local role anon;
set local request.jwt.claims = '';

do $$
begin
  begin
    perform count(*) from public.todos;
    raise exception 'FAIL: anon이 todos를 조회할 수 있다';
  exception
    when insufficient_privilege then
      null;  -- 테이블 권한 단계에서 이미 막힘
  end;
end
$$;
commit;

\echo '    OK: 권한 단계에서 차단됨'


\echo '--- 6. updated_at 트리거'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111"}';

do $$
declare
  before_ts timestamptz;
  after_noop timestamptz;
  after_real timestamptz;
begin
  select updated_at into before_ts from public.todos where title = 'Alice 우유 사기';

  -- 같은 값으로 덮어쓰기 → updated_at 유지되어야 한다
  update public.todos set title = 'Alice 우유 사기' where title = 'Alice 우유 사기';
  select updated_at into after_noop from public.todos where title = 'Alice 우유 사기';
  if after_noop <> before_ts then
    raise exception 'FAIL: 값이 안 바뀐 update에도 updated_at이 갱신됐다';
  end if;

  perform pg_sleep(0.01);

  -- 실제 변경 → updated_at 갱신되어야 한다
  update public.todos set is_done = true where title = 'Alice 우유 사기';
  select updated_at into after_real from public.todos where title = 'Alice 우유 사기';
  if after_real <= before_ts then
    raise exception 'FAIL: 실제 변경인데 updated_at이 갱신되지 않았다';
  end if;
end
$$;
commit;

\echo '    OK: 실제 변경에만 갱신된다'


\echo '--- 7. 제목 제약'

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111"}';

do $$
begin
  begin
    insert into public.todos (title) values ('   ');
    raise exception 'FAIL: 공백만 있는 제목이 통과했다';
  exception
    when check_violation then null;
  end;

  begin
    insert into public.todos (title) values (repeat('x', 501));
    raise exception 'FAIL: 501자 제목이 통과했다';
  exception
    when check_violation then null;
  end;
end
$$;
commit;

\echo '    OK: 공백 제목과 길이 초과가 거부된다'


\echo '--- 8. 사용자 삭제 시 할 일도 함께 지워진다 (on delete cascade)'

do $$
declare
  remaining int;
begin
  delete from auth.users where id = '11111111-1111-1111-1111-111111111111';
  select count(*) into remaining from public.todos
    where user_id = '11111111-1111-1111-1111-111111111111';
  if remaining <> 0 then
    raise exception 'FAIL: 사용자를 지웠는데 할 일 %건이 남았다', remaining;
  end if;
end
$$;

\echo '    OK: cascade 동작 확인'

\echo ''
\echo '=== 전체 통과 ==='
