/**
 * 앱의 유일한 도메인 모델.
 *
 * 저장 계층(`@/lib/storage`)과 화면이 공유하는 타입이라 여기 한 곳에만 둔다.
 * 필드가 바뀌면 저장 스키마 버전도 함께 올린다 (2단계에서 구현).
 */
export type Todo = {
  /** expo-crypto의 randomUUID()로 생성한다. */
  id: string;
  title: string;
  isDone: boolean;
  /** 마감일. 없으면 null. ISO 8601 문자열로만 저장한다. */
  dueDate: string | null;
  /** ISO 8601 문자열. */
  createdAt: string;
  /** ISO 8601 문자열. */
  updatedAt: string;
};
