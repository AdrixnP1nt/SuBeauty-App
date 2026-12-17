import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useMemo, useState } from 'react';
import { ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { formatGs } from '@subeauty/shared';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { colors, shared } from '../../src/theme';
import { useCreateCategory, useExpenseCategories, useFinanceSummary, useRegisterTransaction } from '../../src/hooks/useFinances';
import { dateGs, localDayBounds, timeGs } from '../../src/utils/dateHelpers';
export default function FinanzasScreen() {
    const [range, setRange] = useState('Hoy');
    const { from, to } = useMemo(() => {
        const { start, end } = localDayBounds();
        if (range === 'Hoy')
            return { from: start, to: end };
        const f = new Date(start);
        if (range === 'Semana')
            f.setDate(f.getDate() - 6);
        if (range === 'Mes')
            f.setMonth(f.getMonth() - 1);
        return { from: f, to: end };
    }, [range]);
    const transactions = useFinanceSummary(from, to);
    const categories = useExpenseCategories();
    const register = useRegisterTransaction();
    const createCategory = useCreateCategory();
    const [amount, setAmount] = useState(0);
    const [amountText, setAmountText] = useState('');
    const [categoryId, setCategoryId] = useState(null);
    const [description, setDescription] = useState('');
    const [newCategory, setNewCategory] = useState('');
    const breakdown = useMemo(() => {
        const byCat = new Map();
        let expenseTotal = 0;
        for (const tx of transactions.data ?? []) {
            if (tx.type !== 'expense')
                continue;
            expenseTotal += tx.amount_gs;
            const name = tx.expense_categories?.name ?? 'Sin categoría';
            const entry = byCat.get(name) ?? { name, total: 0 };
            entry.total += tx.amount_gs;
            byCat.set(name, entry);
        }
        const list = [...byCat.values()].sort((a, b) => b.total - a.total);
        return { list, expenseTotal };
    }, [transactions.data]);
    const saveExpense = () => {
        register.mutate({ type: 'expense', amount_gs: amount, category_id: categoryId, description: description || null }, {
            onSuccess: () => {
                setAmount(0);
                setAmountText('');
                setDescription('');
            },
        });
    };
    return (_jsxs(ScreenTemplate, { title: "Finanzas", subtitle: "Caja real en Guaran\u00EDes", children: [_jsxs(View, { style: shared.card, children: [_jsx(Text, { style: styles.cardTitle, children: "Nuevo gasto" }), _jsx(GsInput, { value: amountText, onChangeGs: (n) => { setAmount(n); setAmountText(n ? String(n) : ''); } }), _jsx(ScrollView, { horizontal: true, showsHorizontalScrollIndicator: false, contentContainerStyle: { gap: 8 }, children: (categories.data ?? []).map((c) => (_jsx(TouchableOpacity, { style: [shared.chip, categoryId === c.id && shared.chipActive], onPress: () => setCategoryId(c.id), children: _jsx(Text, { style: [shared.chipText, categoryId === c.id && { color: colors.white }], children: c.name }) }, c.id))) }), _jsxs(View, { style: styles.rowGap, children: [_jsx(TextInput, { style: [styles.input, { flex: 1 }], placeholder: "Nueva categor\u00EDa", value: newCategory, onChangeText: setNewCategory, placeholderTextColor: colors.textMuted }), _jsx(TouchableOpacity, { style: [shared.button, { flex: 0.4, paddingVertical: 8 }], disabled: !newCategory.trim() || createCategory.isPending, onPress: () => createCategory.mutate(newCategory.trim(), { onSuccess: () => setNewCategory('') }), children: _jsx(Text, { style: shared.buttonText, children: "+ Categor\u00EDa" }) })] }), _jsx(TextInput, { style: styles.input, placeholder: "Nota (opcional)", value: description, onChangeText: setDescription, placeholderTextColor: colors.textMuted }), _jsxs(Text, { style: styles.cardSub, children: ["Se guardar\u00E1 con fecha y hora del dispositivo: ", `${dateGs(new Date().toISOString())} ${timeGs(new Date().toISOString())}`] }), _jsx(TouchableOpacity, { style: shared.button, disabled: amount <= 0 || register.isPending, onPress: saveExpense, children: _jsx(Text, { style: shared.buttonText, children: register.isPending ? 'Guardando...' : 'Guardar gasto' }) })] }), _jsx(View, { style: styles.rowGap, children: ['Hoy', 'Semana', 'Mes'].map((r) => (_jsx(TouchableOpacity, { style: [shared.chip, range === r && shared.chipActive], onPress: () => setRange(r), children: _jsx(Text, { style: [shared.chipText, range === r && { color: colors.white }], children: r }) }, r))) }), _jsxs(View, { style: shared.cardDark, children: [_jsx(Kpi, { label: "Total Ganado", value: `+${formatGs(transactions.summary.totalIncome)}`, color: colors.gold }), _jsx(Kpi, { label: "Total Gastado", value: `-${formatGs(transactions.summary.totalExpense)}`, color: colors.expense }), _jsx(Kpi, { label: "Balance Neto", value: formatGs(transactions.summary.balance), color: colors.white }), _jsx(Text, { style: styles.disclaimer, children: "Los recordatorios y deudas (Por Cobrar) no suman al Balance Neto." })] }), _jsx(Text, { style: styles.section, children: "Gastos por categor\u00EDa" }), breakdown.list.map((c) => (_jsxs(View, { style: styles.breakRow, children: [_jsx(Text, { style: styles.breakName, children: c.name }), _jsx(Text, { style: styles.breakAmount, children: `${formatGs(c.total)} · ${breakdown.expenseTotal > 0 ? Math.round((c.total / breakdown.expenseTotal) * 100) : 0}%` })] }, c.name))), _jsx(Text, { style: styles.section, children: "Movimientos recientes" }), (transactions.data ?? []).slice(0, 20).map((t) => (_jsx(View, { style: shared.card, children: _jsxs(View, { style: styles.breakRow, children: [_jsxs(View, { style: { flex: 1 }, children: [_jsx(Text, { style: styles.cardSub, children: `${t.expense_categories?.name ?? t.description ?? (t.type === 'income' ? 'Ingreso' : 'Gasto')} · ${timeGs(t.device_recorded_at)}` }), t.description ? _jsx(Text, { style: styles.cardSub2, children: t.description }) : null] }), _jsxs(Text, { style: { fontWeight: '800', color: t.type === 'income' ? colors.income : colors.expense }, children: [t.type === 'income' ? '+' : '-', formatGs(t.amount_gs)] })] }) }, t.id)))] }));
}
function Kpi({ label, value, color }) {
    return (_jsxs(View, { style: { gap: 2 }, children: [_jsx(Text, { style: [styles.kpiLabel, { color }], children: label }), _jsx(Text, { style: styles.kpiValue, children: value })] }));
}
const styles = StyleSheet.create({
    cardTitle: { fontSize: 16, fontWeight: '700', color: colors.textDark },
    cardSub: { fontSize: 12, color: colors.textMuted },
    cardSub2: { fontSize: 13, color: colors.textDark },
    section: { fontSize: 16, fontWeight: '700', color: colors.textDark },
    rowGap: { flexDirection: 'row', gap: 8, alignItems: 'center' },
    breakRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', backgroundColor: colors.white, borderRadius: 12, padding: 12 },
    breakName: { fontSize: 14, color: colors.textDark, fontWeight: '600', flex: 1 },
    breakAmount: { fontSize: 13, color: colors.textMuted },
    kpiLabel: { fontSize: 12, letterSpacing: 1, fontWeight: '700' },
    kpiValue: { fontSize: 20, fontWeight: '800', color: colors.white },
    disclaimer: { fontSize: 11, color: '#B9AFA6', marginTop: 4 },
    input: { backgroundColor: colors.white, borderRadius: 12, borderWidth: 1, borderColor: colors.gold, paddingHorizontal: 14, paddingVertical: 10, fontSize: 15, color: colors.textDark },
});
