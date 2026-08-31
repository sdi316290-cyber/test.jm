import { Colors, type ColorScheme, type ThemeColors } from '@/constants/theme';
import { useColorScheme } from '@/hooks/use-color-scheme';

/** 현재 명암 모드. 웹 정적 렌더링에서는 하이드레이션 전까지 'light'로 고정된다. */
export function useThemeScheme(): ColorScheme {
  return useColorScheme() === 'dark' ? 'dark' : 'light';
}

/** 현재 명암 모드에 맞는 색상 토큰. */
export function useThemeColors(): ThemeColors {
  return Colors[useThemeScheme()];
}
