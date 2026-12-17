import React, { useMemo, useState } from 'react';
import { ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { formatGs } from '@subeauty/shared';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { colors, shared } from '../../src/theme';
import { useCreateCategory, useExpenseCategories, useFinanceSummary, useRegisterTransaction } from '../../src/hooks/useFinances';
import { dateGs, localDayBounds, timeGs } from '../../src/utils/dateHelpers';

type Range = 'Hoy' | 'Semana' | 'Mes';

export default function FinanzasScreen() {
  const [range, setRange] = useState<Range>('Hoy');
  const { from, to } = useMemo(() => {
    const { start, end } = localDayBounds();
    if (range === 'Hoy') return { from: start, to: end };
    const f = new Date(start);
    if (range === 'Semana') f.setDate(f.getDate() - 6);
    if (range === 'Mes') f.setMonth(f.getMonth() - 1);
    return { from: f, to: end };
  }, [range]);

  const transactions = useFinanceSummary(from, to);
  const categories = useExpenseCategories();
  const register = useRegisterTransaction();
  const createCategory = useCreateCategory();

  const [amount, setAmount] = useState(0);
  const [amountText, setAmountText] = useState('');
  const [categoryId, setCategoryId] = useState<string | null>(null);
  const [description, setDescription] = useState('');
  const [newCategory, setNewCategory] = useState('');

  const breakdown = useMemo(() => {
    const byCat = new Map<string, { name: string; total: number }>();
    let expenseTotal = 0;
    for (const tx of transactions.data ?? []) {
      if (tx.type !== 'expense') continue;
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
    register.mutate(
      { type: 'expense', amount_gs: amount, category_id: categoryId, description: description || null },
      {
        onSuccess: () => {
          setAmount(0);
          setAmountText('');
          setDescription('');
        },
      }
    );
  };

  return (
    <ScreenTemplate title="Finanzas" subtitle="Caja real en Guaraníes">
      <View style={shared.card}>
        <Text style={styles.cardTitle}>Nuevo gasto</Text>
        <GsInput value={amountText} onChangeGs={(n) => { setAmount(n); setAmountText(n ? String(n) : ''); }} />
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
          {(categories.data ?? []).map((c) => (
            <TouchableOpacity key={c.id} style={[shared.chip, categoryId === c.id && shared.chipActive]} onPress={() => setCategoryId(c.id)}>
              <Text style={[shared.chipText, categoryId === c.id && { color: colors.white }]}>{c.name}</Text>
            </TouchableOpacity>
          ))}
        </ScrollView>
        <View style={styles.rowGap}>
          <TextInput style={[styles.input, { flex: 1 }]} placeholder="Nueva categoría" value={newCategory} onChangeText={setNewCategory} placeholderTextColor={colors.textMuted} />
          <TouchableOpacity
            style={[shared.button, { flex: 0.4, paddingVertical: 8 }]}
            disabled={!newCategory.trim() || createCategory.isPending}
            onPress={() => createCategory.mutate(newCategory.trim(), { onSuccess: () => setNewCategory('') })}
          >
            <Text style={shared.buttonText}>+ Categoría</Text>
          </TouchableOpacity>
        </View>
        <TextInput style={styles.input} placeholder="Nota (opcional)" value={description} onChangeText={setDescription} placeholderTextColor={colors.textMuted} />
        <Text style={styles.cardSub}>
          Se guardará con fecha y hora del dispositivo: {`${dateGs(new Date().toISOString())} ${timeGs(new Date().toISOString())}`}
        </Text>
        <TouchableOpacity style={shared.button} disabled={amount <= 0 || register.isPending} onPress={saveExpense}>
          <Text style={shared.buttonText}>{register.isPending ? 'Guardando...' : 'Guardar gasto'}</Text>
        </TouchableOpacity>
      </View>

      <View style={styles.rowGap}>
        {(['Hoy', 'Semana', 'Mes'] as Range[]).map((r) => (
          <TouchableOpacity key={r} style={[shared.chip, range === r && shared.chipActive]} onPress={() => setRange(r)}>
            <Text style={[shared.chipText, range === r && { color: colors.white }]}>{r}</Text>
          </TouchableOpacity>
        ))}
      </View>

      <View style={shared.cardDark}>
        <Kpi label="Total Ganado" value={`+${formatGs(transactions.summary.totalIncome)}`} color={colors.gold} />
        <Kpi label="Total Gastado" value={`-${formatGs(transactions.summary.totalExpense)}`} color={colors.expense} />
        <Kpi label="Balance Neto" value={formatGs(transactions.summary.balance)} color={colors.white} />
        <Text style={styles.disclaimer}>Los recordatorios y deudas (Por Cobrar) no suman al Balance Neto.</Text>
      </View>

      <Text style={styles.section}>Gastos por categoría</Text>
      {breakdown.list.map((c) => (
        <View key={c.name} style={styles.breakRow}>
          <Text style={styles.breakName}>{c.name}</Text>
          <Text style={styles.breakAmount}>
            {`${formatGs(c.total)} · ${breakdown.expenseTotal > 0 ? Math.round((c.total / breakdown.expenseTotal) * 100) : 0}%`}
          </Text>
        </View>
      ))}

      <Text style={styles.section}>Movimientos recientes</Text>
      {(transactions.data ?? []).slice(0, 20).map((t) => (
        <View key={t.id} style={shared.card}>
          <View style={styles.breakRow}>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardSub}>{`${t.expense_categories?.name ?? t.description ?? (t.type === 'income' ? 'Ingreso' : 'Gasto')} · ${timeGs(t.device_recorded_at)}`}</Text>
              {t.description ? <Text style={styles.cardSub2}>{t.description}</Text> : null}
            </View>
            <Text style={{ fontWeight: '800', color: t.type === 'income' ? colors.income : colors.expense }}>
              {t.type === 'income' ? '+' : '-'}{formatGs(t.amount_gs)}
            </Text>
          </View>
        </View>
      ))}
    </ScreenTemplate>
  );
}

function Kpi({ label, value, color }: { label: string; value: string; color: string }) {
  return (
    <View style={{ gap: 2 }}>
      <Text style={[styles.kpiLabel, { color }]}>{label}</Text>
      <Text style={styles.kpiValue}>{value}</Text>
    </View>
  );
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
