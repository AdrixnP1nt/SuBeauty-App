import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { ActivityIndicator, ScrollView, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { colors } from '../theme';
/** Plantilla base de pantallas SuBeautyAPP: SafeArea, jerarquía clara y carga uniforme. */
export function ScreenTemplate({ title, subtitle, loading = false, children }) {
    return (_jsxs(SafeAreaView, { style: styles.safeArea, edges: ['top'], children: [_jsxs(View, { style: styles.header, children: [_jsx(Text, { style: styles.title, children: title }), subtitle ? _jsx(Text, { style: styles.subtitle, children: subtitle }) : null] }), loading ? (_jsx(View, { style: styles.center, children: _jsx(ActivityIndicator, { size: "large", color: colors.gold }) })) : (_jsx(ScrollView, { contentContainerStyle: styles.content, keyboardShouldPersistTaps: "handled", children: children }))] }));
}
const styles = StyleSheet.create({
    safeArea: { flex: 1, backgroundColor: colors.cream },
    header: { paddingHorizontal: 16, paddingTop: 12, paddingBottom: 8 },
    title: { fontSize: 22, fontWeight: '700', color: colors.textDark },
    subtitle: { fontSize: 13, color: colors.textMuted, marginTop: 2 },
    content: { padding: 16, gap: 12 },
    center: { flex: 1, justifyContent: 'center', alignItems: 'center' },
});
