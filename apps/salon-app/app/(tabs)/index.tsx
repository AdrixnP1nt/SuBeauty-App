import React, { useEffect, useMemo, useState } from 'react';
import { Modal, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { useRouter } from 'expo-router';
import { formatGs } from '@subeauty/shared';
import { Ionicons } from '@expo/vector-icons';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { StatusBadge } from '../../src/components/StatusBadge';
import { colors, shared } from '../../src/theme';
import { useMyProfile } from '../../src/hooks/useAuth';
import { useClients } from '../../src/hooks/useDirectory';
import { useCompleteAppointment, useTodayAppointments } from '../../src/hooks/useAppointments';
import {
  useActiveDebts,
  useApplyDebtPayment,
  useConvertReminderToDebt,
  useCreateReminder,
  usePendingReminders,
  useSettleReminder,
} from '../../src/hooks/useDebts';
import { useRegisterTransaction } from '../../src/hooks/useFinances';
import { dateGs, timeGs } from '../../src/utils/dateHelpers';
import { scheduleDailyAgendaNotification } from '../../src/lib/notifications';

export default function HomeScreen() {
  const router = useRouter();
  const { data: profile } = useMyProfile();
  const today = useTodayAppointments();
  const scheduled = useMemo(() => today.data?.filter((a) => a.status === 'scheduled') ?? [], [today.data]);
  const reminders = usePendingReminders();
  const debts = useActiveDebts();
  const complete = useCompleteAppointment();
  const settle = useSettleReminder();
  const toDebt = useConvertReminderToDebt();

  // Recalcula la notificación diaria consolidada cada vez que cambia la agenda de hoy.
  useEffect(() => {
    if (today.data) {
      void scheduleDailyAgendaNotification(
        today.data.map((a) => ({ full_name: a.clients?.full_name ?? 'Clienta', starts_at: a.starts_at }))
      );
    }
  }, [today.data]);

  const [finishingId, setFinishingId] = useState<string | null>(null);
  const [reminderModal, setReminderModal] = useState(false);
  const [quickType, setQuickType] = useState<'income' | 'expense' | null>(null);
  const [amount, setAmount] = useState(0);
  const [amountText, setAmountText] = useState('');
  const [payDebtId, setPayDebtId] = useState<string | null>(null);
  const [reminderClientId, setReminderClientId] = useState('');
  const [note, setNote] = useState('');
  const [finishAmount, setFinishAmount] = useState(0);
  const [finishAmountText, setFinishAmountText] = useState('');

  const clients = useClients('');
  const createReminder = useCreateReminder();
  const registerTx = useRegisterTransaction();
  const applyPayment = useApplyDebtPayment();
  const finishing = today.data?.find((a) => a.id === finishingId) ?? null;

  const resetAmounts = () => {
    setAmount(0);
    setAmountText('');
    setNote('');
  };

  const openFinish = (id: string, total: number) => {
    setFinishAmount(total);
    setFinishAmountText(total ? String(total) : '');
    setFinishingId(id);
  };

  return (
    <ScreenTemplate title="Inicio" subtitle={`${dateGs(new Date().toISOString())} · ${profile?.full_name ?? ''}`}>
      <View style={shared.cardDark}>
        <Text style={styles.kpiLabel}>HOY</Text>
        <Text style={styles.kpiValue}>
          {`${scheduled.length} turno${scheduled.length === 1 ? '' : 's'} · ${reminders.data?.length ?? 0} por cobrar · ${formatGs((reminders.data ?? []).reduce((s, r) => s + r.amount_gs, 0))}`}
        </Text>
      </View>

      <View style={styles.quickRow}>
        <QuickAction icon={<Ionicons name="add-circle-outline" size={18} color={colors.gold} />} label="Agendar Turno" onPress={() => router.push('/(tabs)/agenda')} />
        <QuickAction icon={<Ionicons name="cash-outline" size={18} color={colors.income} />} label="Cobro Rápido" onPress={() => setQuickType('income')} />
        <QuickAction icon={<Ionicons name="arrow-down-circle-outline" size={18} color={colors.expense} />} label="Nuevo Gasto" onPress={() => setQuickType('expense')} />
      </View>

      <SectionTitle text="Turnos de Hoy" />
      {scheduled.map((a) => (
        <View key={a.id} style={shared.card}>
          <View style={styles.row}>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardTitle}>{a.clients?.full_name ?? 'Clienta'}</Text>
              <Text style={styles.cardSub}>{`${timeGs(a.starts_at)} · ${formatGs(a.total_amount_gs)}`}</Text>
            </View>
            <StatusBadge status={a.payment_status} />
          </View>
          <TouchableOpacity style={shared.button} onPress={() => openFinish(a.id, a.total_amount_gs)}>
            <Text style={shared.buttonText}>Finalizar / Cobrar</Text>
          </TouchableOpacity>
        </View>
      ))}
      {scheduled.length === 0 && !today.isLoading ? <Text style={styles.empty}>Sin turnos para hoy.</Text> : null}

      <SectionTitle text="Recordatorios de Pago" actionLabel="+ Nuevo" onAction={() => setReminderModal(true)} />
      {(reminders.data ?? []).map((r) => (
        <View key={r.id} style={shared.card}>
          <Text style={styles.cardTitle}>{r.clients?.full_name ?? 'Clienta'}</Text>
          <Text style={styles.cardSub}>{`${formatGs(r.amount_gs)}${r.note ? ` · ${r.note}` : ''}`}</Text>
          <View style={styles.rowGap}>
            <TouchableOpacity style={[shared.button, { flex: 1, backgroundColor: colors.income }]} disabled={settle.isPending} onPress={() => settle.mutate(r.id)}>
              <Text style={shared.buttonText}>Cobrar</Text>
            </TouchableOpacity>
            <TouchableOpacity style={[shared.button, { flex: 1, backgroundColor: colors.expense }]} disabled={toDebt.isPending} onPress={() => toDebt.mutate(r.id)}>
              <Text style={shared.buttonText}>Pasar a Deuda</Text>
            </TouchableOpacity>
          </View>
        </View>
      ))}
      {(reminders.data ?? []).length === 0 && !reminders.isLoading ? <Text style={styles.empty}>Sin recordatorios pendientes.</Text> : null}

      <SectionTitle text="Deudas Activas" />
      {(debts.data ?? []).map((d) => (
        <View key={d.id} style={shared.card}>
          <View style={styles.row}>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardTitle}>{d.clients?.full_name ?? 'Clienta'}</Text>
              <Text style={styles.cardSub}>{`Pendiente ${formatGs(d.remaining_amount_gs)} de ${formatGs(d.original_amount_gs)} · cada ${d.reminder_interval_days} días`}</Text>
            </View>
            <StatusBadge status={d.status} />
          </View>
          <TouchableOpacity style={shared.button} onPress={() => { resetAmounts(); setPayDebtId(d.id); }}>
            <Text style={shared.buttonText}>Registrar Abono</Text>
          </TouchableOpacity>
        </View>
      ))}
      {(debts.data ?? []).length === 0 && !debts.isLoading ? <Text style={styles.empty}>Sin deudas activas.</Text> : null}

      {/* Modal: finalizar cita en 1 toque */}
      <Modal visible={!!finishing} transparent animationType="slide" onRequestClose={() => setFinishingId(null)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>Finalizar: {finishing?.clients?.full_name ?? ''}</Text>
            <Text style={styles.cardSub}>{timeGs(finishing?.starts_at ?? new Date().toISOString())}</Text>
            <GsInput value={finishAmountText} onChangeGs={(n) => { setFinishAmount(n); setFinishAmountText(n ? String(n) : ''); }} autoFocus />
            {finishAmount <= 0 ? <Text style={styles.cardSub}>Ingresá el monto cobrado en Gs. para cerrar la cita.</Text> : null}
            <TouchableOpacity
              style={[shared.button, { backgroundColor: colors.income }]}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishing!.id, p_payment_status: 'paid', p_amount_gs: finishAmount }); setFinishingId(null); }}
            >
              <Text style={shared.buttonText}>Pagó total</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={shared.button}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishing!.id, p_payment_status: 'reminder', p_amount_gs: finishAmount }); setFinishingId(null); }}
            >
              <Text style={shared.buttonText}>Paga después</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[shared.button, { backgroundColor: colors.expense }]}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishing!.id, p_payment_status: 'debt', p_amount_gs: finishAmount }); setFinishingId(null); }}
            >
              <Text style={shared.buttonText}>No pagó (Deuda)</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setFinishingId(null)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>

      {/* Modal: nuevo recordatorio rápido */}
      <Modal visible={reminderModal} transparent animationType="slide" onRequestClose={() => setReminderModal(false)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>Nuevo recordatorio de pago</Text>
            {(clients.data ?? []).slice(0, 8).map((c) => (
              <TouchableOpacity key={c.id} style={[styles.pill, reminderClientId === c.id && styles.pillActive]} onPress={() => setReminderClientId(c.id)}>
                <Text>{c.nickname ?? c.full_name}</Text>
              </TouchableOpacity>
            ))}
            <GsInput value={amountText} onChangeGs={(n) => { setAmount(n); setAmountText(n ? String(n) : ''); }} />
            <TextInputLight value={note} onChangeText={setNote} placeholder="Nota (opcional)" />
            <TouchableOpacity
              style={shared.button}
              disabled={!reminderClientId || amount <= 0 || createReminder.isPending}
              onPress={() => {
                createReminder.mutate(
                  { client_id: reminderClientId, amount_gs: amount, note },
                  { onSuccess: () => { setReminderModal(false); setNote(''); setReminderClientId(''); resetAmounts(); } }
                );
              }}
            >
              <Text style={shared.buttonText}>Guardar</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setReminderModal(false)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>

      {/* Modal: cobro rápido / nuevo gasto */}
      <Modal visible={!!quickType} transparent animationType="slide" onRequestClose={() => { setQuickType(null); resetAmounts(); }}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>{quickType === 'income' ? 'Cobro rápido (ingreso real)' : 'Nuevo gasto'}</Text>
            <GsInput value={amountText} onChangeGs={(n) => { setAmount(n); setAmountText(n ? String(n) : ''); }} autoFocus />
            <Text style={styles.cardSub}>Se guardará con la fecha y hora exacta del dispositivo.</Text>
            <TouchableOpacity
              style={shared.button}
              disabled={amount <= 0 || registerTx.isPending}
              onPress={() => {
                registerTx.mutate(
                  { type: quickType === 'income' ? 'income' : 'expense', amount_gs: amount, description: quickType === 'income' ? 'Cobro rápido' : 'Gasto rápido' },
                  { onSuccess: () => { setQuickType(null); resetAmounts(); } }
                );
              }}
            >
              <Text style={shared.buttonText}>Guardar</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => { setQuickType(null); resetAmounts(); }}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>

      {/* Modal: abono de deuda */}
      <Modal visible={!!payDebtId} transparent animationType="slide" onRequestClose={() => { setPayDebtId(null); resetAmounts(); }}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>Registrar abono</Text>
            <GsInput value={amountText} onChangeGs={(n) => { setAmount(n); setAmountText(n ? String(n) : ''); }} autoFocus />
            <TouchableOpacity
              style={shared.button}
              disabled={amount <= 0 || applyPayment.isPending}
              onPress={() => {
                applyPayment.mutate(
                  { p_debt_id: payDebtId!, p_amount_gs: amount },
                  { onSuccess: () => { setPayDebtId(null); resetAmounts(); } }
                );
              }}
            >
              <Text style={shared.buttonText}>Aplicar abono</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => { setPayDebtId(null); resetAmounts(); }}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>
    </ScreenTemplate>
  );
}

function QuickAction({ icon, label, onPress }: { icon: React.ReactNode; label: string; onPress: () => void }) {
  return (
    <TouchableOpacity style={styles.quickItem} onPress={onPress}>
      {icon}
      <Text style={styles.quickLabel}>{label}</Text>
    </TouchableOpacity>
  );
}

function SectionTitle({ text, actionLabel, onAction }: { text: string; actionLabel?: string; onAction?: () => void }) {
  return (
    <View style={styles.rowBetween}>
      <Text style={styles.section}>{text}</Text>
      {actionLabel && onAction ? (
        <TouchableOpacity onPress={onAction}>
          <Text style={styles.link}>{actionLabel}</Text>
        </TouchableOpacity>
      ) : null}
    </View>
  );
}

function TextInputLight({ value, onChangeText, placeholder }: { value: string; onChangeText: (t: string) => void; placeholder: string }) {
  return (
    <TextInput
      style={styles.inputField}
      value={value}
      onChangeText={onChangeText}
      placeholder={placeholder}
      placeholderTextColor={colors.textMuted}
    />
  );
}

const styles = StyleSheet.create({
  kpiLabel: { color: colors.gold, fontWeight: '700', letterSpacing: 1 },
  kpiValue: { color: colors.white, fontSize: 16, marginTop: 4 },
  quickRow: { flexDirection: 'row', gap: 8 },
  quickItem: { flex: 1, backgroundColor: colors.white, borderRadius: 14, padding: 12, alignItems: 'center', gap: 6 },
  quickLabel: { fontSize: 12, color: colors.textDark, textAlign: 'center', fontWeight: '600' },
  section: { fontSize: 16, fontWeight: '700', color: colors.textDark },
  row: { flexDirection: 'row', alignItems: 'center' },
  rowBetween: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  rowGap: { flexDirection: 'row', gap: 8 },
  cardTitle: { fontSize: 16, fontWeight: '700', color: colors.textDark },
  cardSub: { fontSize: 13, color: colors.textMuted },
  empty: { color: colors.textMuted, textAlign: 'center' },
  link: { color: colors.gold, textAlign: 'center', marginTop: 8, fontWeight: '600' },
  modalBack: { flex: 1, backgroundColor: 'rgba(30,27,24,0.6)', justifyContent: 'flex-end' },
  modalCard: { backgroundColor: colors.cream, borderTopLeftRadius: 24, borderTopRightRadius: 24, padding: 20, gap: 12 },
  pill: { paddingHorizontal: 12, paddingVertical: 8, borderRadius: 999, backgroundColor: colors.white, borderWidth: 1, borderColor: colors.gold },
  pillActive: { backgroundColor: colors.gold },
  inputField: { fontSize: 15, color: colors.textDark, paddingVertical: 10 },
});
