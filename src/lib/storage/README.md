# 저장 계층 (2단계에서 구현)

화면 컴포넌트는 AsyncStorage를 직접 호출하지 않는다. 반드시 여기의
`TodoRepository` 인터페이스만 통해서 접근한다. 나중에 SQLite나 서버 동기화로
바꿀 때 구현체만 교체하면 되도록 하기 위함이다.

들어올 파일:

- `todo-repository.ts` — `TodoRepository` 인터페이스 (list / create / update / remove / clear)
- `async-storage-todo-repository.ts` — 인터페이스를 구현하는 클래스 하나
- `schema.ts` — `todos:v1` 키와 스키마 버전, 마이그레이션 처리

읽기/쓰기 실패는 앱을 죽이지 않고, 파싱 불가능한 데이터는 빈 목록으로 폴백한다.
