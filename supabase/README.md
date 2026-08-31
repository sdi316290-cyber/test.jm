# Supabase 스키마

```
supabase/
├── schema.sql          # 테이블 + 인덱스 + updated_at 트리거 + RLS 정책
├── tests/
│   ├── _stub.sql       # 로컬 검증용 Supabase 환경 스텁 (실제 프로젝트엔 실행 금지)
│   └── rls_test.sql    # RLS가 실제로 막는지 뚫어보는 테스트
└── README.md
```

## 적용

Supabase 대시보드 → **SQL Editor** → New query 에 `schema.sql` 내용을 붙여넣고 실행한다.

`schema.sql`은 여러 번 실행해도 안전하다(idempotent). 정책을 고칠 때는 파일을 수정한 뒤
통째로 다시 실행하면 된다.

적용 후 대시보드 **Table Editor → todos** 에서 테이블 이름 옆에 `RLS enabled` 배지가
보이는지 확인한다. 안 보이면 정책이 적용되지 않은 것이므로 그대로 두면 안 된다.

## 보안 설계 요약

| 동작 | 정책 조건 | 대상 역할 |
| --- | --- | --- |
| select | `auth.uid() = user_id` | `authenticated` |
| insert | `auth.uid() = user_id` (with check) | `authenticated` |
| update | `auth.uid() = user_id` (using + with check) | `authenticated` |
| delete | `auth.uid() = user_id` | `authenticated` |

- `anon`은 테이블 권한 자체가 `revoke` 되어 있어 정책 이전 단계에서 막힌다.
- `user_id`는 `default auth.uid()`라 클라이언트가 보내지 않아도 채워진다.
  보내더라도 insert 정책의 `with check`가 남의 id를 거부한다.
- `service_role` 키는 **설계상 RLS를 통째로 우회한다.** 서버 환경에서만 쓰고
  클라이언트 코드나 `EXPO_PUBLIC_` 변수에는 절대 넣지 않는다.

### update 정책에서 주의할 점

`using`과 `with check`는 검사 시점이 다르다.

- `using` → 어떤 **기존** 행을 수정 대상으로 삼을 수 있는가
- `with check` → 수정 **이후**의 행이 어떤 모습이어야 하는가

`with check`를 생략하면 Postgres가 `using` 식을 신규 행 검사에 재사용하므로 그것만으로도
안전하다. 위험한 건 `with check (true)`처럼 느슨하게 두는 경우로, 이때는
`update todos set user_id = '<남의 id>'` 한 줄로 행 소유권이 넘어간다.

## 로컬에서 RLS 검증하기

실제 Supabase에 붙기 전에, 로컬 Postgres에서 정책이 진짜로 막는지 확인할 수 있다.
Postgres 14 이상이면 된다.

```bash
# 1. 빈 DB 준비
createdb todos_rls_test

# 2. Supabase 환경 스텁 → 스키마 → 테스트 순서로 적용
psql -d todos_rls_test -v ON_ERROR_STOP=1 -f supabase/tests/_stub.sql
psql -d todos_rls_test -v ON_ERROR_STOP=1 -f supabase/schema.sql
psql -d todos_rls_test -v ON_ERROR_STOP=1 -f supabase/tests/rls_test.sql
```

마지막에 `=== 전체 통과 ===`가 나오면 성공이다. 하나라도 뚫리면 그 지점에서 멈춘다.

테스트가 확인하는 것:

1. RLS 활성화 여부, 정책 4종, 복합 인덱스 존재
2. 본인 할 일 추가 + `user_id` 자동 설정
3. 남의 할 일 조회/수정/삭제 차단
4. 남의 명의로 추가 차단 (insert `with check`)
5. 내 행의 소유권 이전 차단 (update `with check`)
6. `anon` 전면 차단
7. `updated_at` 트리거 (실제 변경에만 갱신)
8. 제목 제약 (공백/길이)
9. 사용자 삭제 시 cascade

> **주의:** `_stub.sql`은 `auth` 스키마와 `auth.uid()`를 흉내내는 파일이다.
> 실제 Supabase 프로젝트에는 절대 실행하지 않는다. 로컬 검증 전용이다.

### 테스트가 의미 있는지 확인한 방법

정책을 일부러 망가뜨린 12가지 변종(예: `update ... with check (true)`,
`select ... using (true)`, RLS 비활성화, 트리거·인덱스·cascade 제거)을 만들어
테스트가 전부 실패로 잡아내는 것을 확인했다.

이 과정에서 실제로 결함을 하나 찾았다. 처음 작성한 소유권 이전 테스트는 `where` 절을
쓰고 있었는데, `where`가 컬럼을 읽어야 하면 Postgres가 **select 정책을 신규 행에도 적용**한다.
그래서 update 정책의 `with check`가 `true`로 망가져 있어도 select 정책이 대신 막아버려
테스트가 구멍을 놓쳤다. `where` 없이 검사하도록 고쳐서 잡히게 만들었다.
