import { Platform, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { FontFamily, FontSize, MaxContentWidth, Radius, Spacing } from '@/constants/theme';
import { useThemeColors } from '@/hooks/use-theme';

/**
 * 1단계 확인용 화면. 웹/iOS/Android에서 앱이 뜨는지만 본다.
 * 3단계에서 실제 할 일 목록 화면으로 교체된다.
 */
export default function HomeScreen() {
  const colors = useThemeColors();
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.screen, { backgroundColor: colors.background, paddingBottom: insets.bottom }]}>
      <View style={styles.content}>
        <Text style={[styles.title, { color: colors.text }]}>할 일 관리</Text>
        <Text style={[styles.subtitle, { color: colors.textSecondary }]}>
          프로젝트 초기 설정이 끝났습니다. 다음 단계에서 로컬 저장 계층을 붙입니다.
        </Text>

        <View style={[styles.card, { backgroundColor: colors.surface, borderColor: colors.border }]}>
          <Row label="플랫폼" value={Platform.OS} />
          <Row label="라우터" value="Expo Router" />
          <Row label="렌더링" value={Platform.OS === 'web' ? '정적 웹 (output: static)' : '네이티브'} />
          <Row label="저장소" value="기기 내부 (AsyncStorage)" />
        </View>
      </View>
    </View>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  const colors = useThemeColors();
  return (
    <View style={styles.row}>
      <Text style={[styles.rowLabel, { color: colors.textMuted }]}>{label}</Text>
      <Text style={[styles.rowValue, { color: colors.text }]}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    alignItems: 'center',
  },
  content: {
    flex: 1,
    width: '100%',
    maxWidth: MaxContentWidth,
    padding: Spacing.xl,
    gap: Spacing.md,
  },
  title: {
    fontFamily: FontFamily?.sans,
    fontSize: FontSize.xl,
    fontWeight: '700',
  },
  subtitle: {
    fontFamily: FontFamily?.sans,
    fontSize: FontSize.md,
    lineHeight: FontSize.md * 1.5,
  },
  card: {
    marginTop: Spacing.md,
    borderWidth: StyleSheet.hairlineWidth,
    borderRadius: Radius.lg,
    padding: Spacing.lg,
    gap: Spacing.sm,
  },
  row: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: Spacing.md,
  },
  rowLabel: {
    fontFamily: FontFamily?.sans,
    fontSize: FontSize.sm,
  },
  rowValue: {
    fontFamily: FontFamily?.mono,
    fontSize: FontSize.sm,
  },
});
