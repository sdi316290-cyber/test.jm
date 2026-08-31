import { useSyncExternalStore } from 'react';
import { useColorScheme as useRNColorScheme } from 'react-native';

const subscribe = () => () => {};
const getClientSnapshot = () => true;
const getServerSnapshot = () => false;

/**
 * 웹은 정적 렌더링(`output: "static"`)이라 HTML이 서버에서 미리 만들어진다.
 * 그 시점에는 사용자의 명암 모드를 알 수 없으므로, 하이드레이션 전까지는
 * 서버가 만든 것과 같은 'light'를 돌려줘 마크업 불일치를 막는다.
 *
 * useSyncExternalStore로 서버/클라이언트 스냅샷을 나눠 두면
 * effect 안에서 setState를 부르지 않고도 같은 결과를 얻는다.
 */
export function useColorScheme() {
  const hasHydrated = useSyncExternalStore(subscribe, getClientSnapshot, getServerSnapshot);
  const colorScheme = useRNColorScheme();

  return hasHydrated ? colorScheme : 'light';
}
