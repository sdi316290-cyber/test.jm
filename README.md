# 할 일 관리 앱

Expo Router 기반 유니버설 앱. 하나의 코드베이스로 웹과 네이티브(iOS/Android)를 지원한다.
웹은 Vercel에 정적 배포하고, 네이티브는 EAS Build로 빌드한다.

**서버와 로그인은 없다.** 데이터는 전부 기기 내부(AsyncStorage)에 저장한다.
백엔드·인증·네트워크 요청 코드는 넣지 않는다.

## 기술 스택

| 영역 | 선택 | 버전 |
| --- | --- | --- |
| 프레임워크 | Expo SDK | 57 (`expo@57.0.18`) |
| 라우팅 | Expo Router | `~57.0.17` |
| 런타임 | React Native / React | 0.86 / 19.2 |
| 웹 | react-native-web, 정적 렌더링(`output: "static"`) | `~0.21.0` |
| 언어 | TypeScript (strict) | 6.0 |
| 로컬 저장 | `@react-native-async-storage/async-storage` | `2.2.0` |
| ID 생성 | `expo-crypto` (`randomUUID`) | `~57.0.2` |
| 상태 관리 | React 내장 상태 + Context (외부 라이브러리 없음) | — |
| 스타일 | React Native StyleSheet + `src/constants/theme.ts` | — |

> AsyncStorage는 npm `latest`(3.x)가 아니라 **Expo SDK 57이 지정한 2.2.0**을 쓴다.
> 자세한 근거는 아래 "버전 확인 근거" 참고.

## 요구 사항

- Node.js 22 이상
- iOS 시뮬레이터는 macOS + Xcode 필요. 없으면 실기기에서 Expo Go로 확인한다.

## 시작하기

```bash
npm install
```

환경 변수는 필요 없다. `.env` 파일도 쓰지 않는다.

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
├── app/                  # Expo Router 라우트 (파일 = 경로)
│   ├── _layout.tsx       # 루트 레이아웃. 전역 Provider가 여기 붙는다
│   └── index.tsx         # "/" 화면
├── components/           # 재사용 UI (3단계)
├── constants/
│   └── theme.ts          # 색상·여백·타이포 토큰. 스타일 값은 전부 여기서 가져온다
├── hooks/
│   ├── use-color-scheme.ts(.web.ts)  # 웹은 하이드레이션 대응 버전이 따로 있다
│   └── use-theme.ts                  # 현재 모드에 맞는 색상 토큰
├── lib/
│   └── storage/          # TodoRepository 인터페이스 + AsyncStorage 구현체 (2단계)
├── types/
│   ├── todo.ts           # Todo 도메인 모델
│   └── expo.d.ts         # Expo 전역 타입 참조
└── global.css            # 웹 전용 CSS 변수 (폰트 스택)
```

경로 별칭: `@/*` → `src/*`, `@/assets/*` → `assets/*`

저장 로직은 `src/lib/storage/`의 `TodoRepository` 인터페이스 뒤에 둔다.
화면 컴포넌트는 AsyncStorage를 직접 호출하지 않는다. 나중에 SQLite나
서버 동기화로 바꿀 때 구현체만 갈아끼우기 위함이다.

## 버전 확인 근거

`expo install`은 Expo API를 호출하는데 이 환경에서는 프록시가 막고 있어,
같은 정보를 담은 원본인 `expo` 패키지의 `bundledNativeModules.json`을 직접 확인했다.
(`expo install`이 참조하는 바로 그 파일이다.)

```bash
npm view expo dist-tags                       # latest = 57.0.18
npm pack expo@57.0.18 && tar -xzf expo-57.0.18.tgz package/bundledNativeModules.json
grep -E 'async-storage|expo-crypto|expo-router' package/bundledNativeModules.json
```

네트워크가 열린 환경에서는 아래 한 줄로 같은 결과를 얻는다.

```bash
npx expo install --check
```

## 진행 상황

- [x] 0. Expo SDK / Expo Router / AsyncStorage 권장 버전 확인
- [x] 1. 프로젝트 초기화 + 폴더 구조 + TypeScript + 웹/iOS/Android 실행 확인
- [ ] 2. 저장 계층 (TodoRepository 인터페이스 + AsyncStorage 구현체 + 스키마 버전)
- [ ] 3. 할 일 CRUD 화면 (목록 / 추가 / 완료 토글 / 수정 / 삭제)
- [ ] 4. 정렬과 필터 (전체·미완료·완료, 마감일 정렬)
- [ ] 5. 빈 목록 상태, 삭제 확인, 접근성 라벨
- [ ] 6. Vercel 배포 설정
