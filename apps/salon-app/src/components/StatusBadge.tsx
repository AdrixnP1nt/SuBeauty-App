import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { colors } from '../theme';

const LABELS: Record<string, { label: string; color: string }> = {
  scheduled: { label: 'Agendada', color: colors.gold },
  completed: { label: 'Atendida', color: colors.income },
  cancelled: { label: 'Cancelada', color: colors.textMuted },
  no_show: { label: 'No vino', color: colors.expense },
  paid: { label: 'Pagada', color: colors.income },
  unpaid: { label: 'Sin cobrar', color: colors.textMuted },
  reminder: { label: 'Pagará después', color: colors.gold },
  debt: { label: 'Deuda', color: colors.expense },
  pending: { label: 'Pendiente', color: colors.gold },
  partial: { label: 'Abono parcial', color: colors.gold },
  open: { label: 'Deuda abierta', color: colors.expense },
  income: { label: 'Ingreso', color: colors.income },
  expense: { label: 'Gasto', color: colors.expense },
};

export function StatusBadge({ status }: { status: string }) {
  const cfg = LABELS[status];
  return (
    <View style={[styles.badge, { borderColor: cfg?.color ?? colors.textMuted }]}>
      <Text style={[styles.text, { color: cfg?.color ?? colors.textMuted }]}>{cfg?.label ?? status}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  badge: { borderWidth: 1, borderRadius: 999, paddingHorizontal: 8, paddingVertical: 2, alignSelf: 'flex-start' },
  text: { fontSize: 11, fontWeight: '600' },
});
