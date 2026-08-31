/**
 * Expo가 제공하는 전역 타입(*.css 같은 에셋 모듈 선언 등)을 끌어온다.
 *
 * 같은 참조가 expo-env.d.ts에도 들어가지만 그 파일은 `expo start`가 생성하고
 * .gitignore 대상이라, 새로 클론한 직후나 CI에서는 존재하지 않는다.
 * 타입체크가 항상 통과하도록 커밋되는 파일에 한 번 더 선언해 둔다.
 */
/// <reference types="expo/types" />
