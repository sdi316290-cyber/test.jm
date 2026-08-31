/**
 * 앱 전역에서 쓰는 디자인 토큰.
 *
 * 스타일은 React Native StyleSheet로만 작성하고, 값은 전부 여기서 가져온다.
 * 웹/네이티브 어디서도 깨지지 않는 값만 둔다 (플랫폼 전용 효과는 넣지 않는다).
 */

import { Platform } from 'react-native';

import '@/global.css';

export const Colors = {
  light: {
    text: '#11181C',
    textSecondary: '#60646C',
    textMuted: '#8B8D98',
    background: '#FFFFFF',
    surface: '#F7F8FA',
    surfaceElevated: '#FFFFFF',
    border: '#E3E5E8',
    tint: '#208AEF',
    tintText: '#FFFFFF',
    danger: '#D93526',
    success: '#2A8F5D',
  },
  dark: {
    text: '#ECEDEE',
    textSecondary: '#B0B4BA',
    textMuted: '#7C7F86',
    background: '#000000',
    surface: '#161719',
    surfaceElevated: '#212225',
    border: '#2E3135',
    tint: '#4DA3F5',
    tintText: '#04121F',
    danger: '#FF6369',
    success: '#48BB82',
  },
} as const;

export type ColorScheme = keyof typeof Colors;
export type ThemeColors = (typeof Colors)[ColorScheme];
export type ThemeColorName = keyof ThemeColors;

/** 4px 기준 스케일. 여백은 전부 이 값으로만 준다. */
export const Spacing = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  xxl: 32,
} as const;

export const Radius = {
  sm: 6,
  md: 10,
  lg: 14,
  pill: 999,
} as const;

export const FontSize = {
  xs: 12,
  sm: 14,
  md: 16,
  lg: 20,
  xl: 28,
} as const;

/**
 * 웹에서는 global.css의 CSS 변수를, 네이티브에서는 시스템 폰트를 쓴다.
 * 폰트 파일을 번들에 넣지 않아 두 플랫폼 모두 로딩 실패 위험이 없다.
 */
export const FontFamily = Platform.select({
  ios: { sans: 'system-ui', mono: 'ui-monospace' },
  web: { sans: 'var(--font-display)', mono: 'var(--font-mono)' },
  default: { sans: 'normal', mono: 'monospace' },
});

/** 넓은 화면(웹/태블릿)에서 본문이 과하게 늘어나지 않도록 제한한다. */
export const MaxContentWidth = 720;
