import { StyleSheet } from 'react-native';
export const colors = {
    cream: '#F7F3EE',
    carbon: '#1E1B18',
    carbonSoft: '#2A2521',
    gold: '#B8925A',
    income: '#2E7D32',
    expense: '#D9534F',
    textDark: '#1E1B18',
    textMuted: '#8A817A',
    white: '#FFFFFF',
};
export const shared = StyleSheet.create({
    screen: { flex: 1, backgroundColor: colors.cream },
    card: { backgroundColor: colors.white, borderRadius: 16, padding: 16, gap: 8, elevation: 1 },
    cardDark: { backgroundColor: colors.carbon, borderRadius: 16, padding: 16, gap: 8 },
    title: { fontSize: 20, fontWeight: '700', color: colors.textDark },
    subtitle: { fontSize: 13, color: colors.textMuted },
    chip: { paddingHorizontal: 12, paddingVertical: 6, borderRadius: 999, backgroundColor: colors.cream, borderWidth: 1, borderColor: colors.gold },
    chipActive: { backgroundColor: colors.gold },
    chipText: { fontSize: 12, color: colors.textDark },
    button: { backgroundColor: colors.gold, borderRadius: 12, paddingVertical: 12, alignItems: 'center' },
    buttonText: { color: colors.white, fontWeight: '700' },
});
