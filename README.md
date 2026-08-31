# 할 일 관리 앱

Expo Router 기반 유니버설 앱. 하나의 코드베이스로 웹과 네이티브(iOS/Android)를 지원한다.
웹은 Vercel에 정적 배포하고, 네이티브는 EAS Build로 빌드한다.

## 기술 스택

| 영역 | 선택 | 버전 |
| --- | --- | --- |
| 프레임워크 | Expo SDK | 57 |
| 라우팅 | Expo Router | 57 |
| 런타임 | React Native / React | 0.86 / 19.2 |
| 웹 | react-native-web, 정적 렌더링(`output: "static"`) | 0.21 |
| 언어 | TypeScript (strict) | 6.0 |
| 스타일 | React Native StyleSheet + `src/constants/theme.ts` | — |

이후 단계에서 추가된다: Supabase(Postgres + Auth), TanStack Query, AsyncStorage.

## 요구 사항

- Node.js 22 이상
- iOS 시뮬레이터는 macOS + Xcode 필요. 없으면 실기기에서 Expo Go로 확인한다.

## 시작하기

```bash
npm install
cp .env.example .env   # 값은 Supabase 프로젝트 생성 후 채운다 (3단계)
```

## 실행

```bash
npm run web       # 웹 (브라우저)
npm run ios       # iOS 시뮬레이터
npm run android   # Android 에뮬레이터
npm start         # 개발 서버만 띄우고 플랫폼은 나중에 선택
```

## 검증

```bash
npm run typecheck   # tsc --noEmit (strict)
npm run lint        # expo lint
npm run build:web   # 정적 웹 빌드 → dist/
```

## 폴더 구조

```
src/
├── app/              # Expo Router 라우트 (파일 = 경로)
│   ├── _layout.tsx   # 루트 레이아웃. 전역 Provider가 여기 붙는다
│   └── index.tsx     # "/" 화면
├── constants/
│   └── theme.ts      # 색상·여백·타이포 토큰. 스타일 값은 전부 여기서 가져온다
├── hooks/
│   ├── use-color-scheme.ts(.web.ts)  # 웹은 하이드레이션 대응 버전이 따로 있다
│   └── use-theme.ts                  # 현재 모드에 맞는 색상 토큰
├── types/            # 전역 타입 선언
└── global.css        # 웹 전용 CSS 변수 (폰트 스택)
```

경로 별칭: `@/*` → `src/*`, `@/assets/*` → `assets/*`

## 환경 변수

`.env`는 **커밋하지 않는다**. `.env.example`만 커밋한다.

- `EXPO_PUBLIC_` 접두사가 붙은 값은 클라이언트 번들에 그대로 포함된다.
  공개돼도 되는 Supabase **anon key**만 여기에 둔다.
- Supabase **service_role key**는 RLS를 우회하므로 클라이언트 코드에 절대 넣지 않는다.

## 진행 상황

- [x] 0. Expo SDK / Expo Router / Supabase JS 권장 버전 확인
- [x] 1. 프로젝트 초기화 + 폴더 구조 + TypeScript + 웹/iOS/Android 빌드 확인
- [x] 2. `supabase/schema.sql` (테이블 + RLS 정책 + updated_at 트리거) — [문서](./supabase/README.md)
- [ ] 3. 인증 (이메일/비밀번호, 세션 유지, 라우트 보호)
- [ ] 4. 할 일 CRUD
- [ ] 5. 오프라인 캐시 + 낙관적 업데이트
- [ ] 6. Vercel 배포 설정
