import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useEffect, useMemo, useState } from 'react';
import { Modal, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { useRouter } from 'expo-router';
import { formatGs } from '@subeauty/shared';
import { ArrowDownCircle, CalendarPlus, Receipt } from 'lucide-react-native';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { StatusBadge } from '../../src/components/StatusBadge';
import { colors, shared } from '../../src/theme';
import { useMyProfile } from '../../src/hooks/useAuth';
import { useClients } from '../../src/hooks/useDirectory';
import { useCompleteAppointment, useTodayAppointments } from '../../src/hooks/useAppointments';
import { useActiveDebts, useApplyDebtPayment, useConvertReminderToDebt, useCreateReminder, usePendingReminders, useSettleReminder, } from '../../src/hooks/useDebts';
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
            void scheduleDailyAgendaNotification(today.data.map((a) => ({ full_name: a.clients?.full_name ?? 'Clienta', starts_at: a.starts_at })));
        }
    }, [today.data]);
    const [finishingId, setFinishingId] = useState(null);
    const [reminderModal, setReminderModal] = useState(false);
    const [quickType, setQuickType] = useState(null);
    const [amount, setAmount] = useState(0);
    const [amountText, setAmountText] = useState('');
    const [payDebtId, setPayDebtId] = useState(null);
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
    const openFinish = (id, total) => {
        setFinishAmount(total);
        setFinishAmountText(total ? String(total) : '');
        setFinishingId(id);
    };
    return (_jsxs(ScreenTemplate, { title: "Inicio", subtitle: `${dateGs(new Date().toISOString())} · ${profile?.full_name ?? ''}`, children: [_jsxs(View, { style: shared.cardDark, children: [_jsx(Text, { style: styles.kpiLabel, children: "HOY" }), _jsx(Text, { style: styles.kpiValue, children: `${scheduled.length} turno${scheduled.length === 1 ? '' : 's'} · ${reminders.data?.length ?? 0} por cobrar · ${formatGs((reminders.data ?? []).reduce((s, r) => s + r.amount_gs, 0))}` })] }), _jsxs(View, { style: styles.quickRow, children: [_jsx(QuickAction, { icon: _jsx(CalendarPlus, { size: 18, color: colors.gold }), label: "Agendar Turno", onPress: () => router.push('/(tabs)/agenda') }), _jsx(QuickAction, { icon: _jsx(Receipt, { size: 18, color: colors.income }), label: "Cobro R\u00E1pido", onPress: () => setQuickType('income') }), _jsx(QuickAction, { icon: _jsx(ArrowDownCircle, { size: 18, color: colors.expense }), label: "Nuevo Gasto", onPress: () => setQuickType('expense') })] }), _jsx(SectionTitle, { text: "Turnos de Hoy" }), scheduled.map((a) => (_jsxs(View, { style: shared.card, children: [_jsxs(View, { style: styles.row, children: [_jsxs(View, { style: { flex: 1 }, children: [_jsx(Text, { style: styles.cardTitle, children: a.clients?.full_name ?? 'Clienta' }), _jsx(Text, { style: styles.cardSub, children: `${timeGs(a.starts_at)} · ${formatGs(a.total_amount_gs)}` })] }), _jsx(StatusBadge, { status: a.payment_status })] }), _jsx(TouchableOpacity, { style: shared.button, onPress: () => openFinish(a.id, a.total_amount_gs), children: _jsx(Text, { style: shared.buttonText, children: "Finalizar / Cobrar" }) })] }, a.id))), scheduled.length === 0 && !today.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin turnos para hoy." }) : null, _jsx(SectionTitle, { text: "Recordatorios de Pago", actionLabel: "+ Nuevo", onAction: () => setReminderModal(true) }), (reminders.data ?? []).map((r) => (_jsxs(View, { style: shared.card, children: [_jsx(Text, { style: styles.cardTitle, children: r.clients?.full_name ?? 'Clienta' }), _jsx(Text, { style: styles.cardSub, children: `${formatGs(r.amount_gs)}${r.note ? ` · ${r.note}` : ''}` }), _jsxs(View, { style: styles.rowGap, children: [_jsx(TouchableOpacity, { style: [shared.button, { flex: 1, backgroundColor: colors.income }], disabled: settle.isPending, onPress: () => settle.mutate(r.id), children: _jsx(Text, { style: shared.buttonText, children: "Cobrar" }) }), _jsx(TouchableOpacity, { style: [shared.button, { flex: 1, backgroundColor: colors.expense }], disabled: toDebt.isPending, onPress: () => toDebt.mutate(r.id), children: _jsx(Text, { style: shared.buttonText, children: "Pasar a Deuda" }) })] })] }, r.id))), (reminders.data ?? []).length === 0 && !reminders.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin recordatorios pendientes." }) : null, _jsx(SectionTitle, { text: "Deudas Activas" }), (debts.data ?? []).map((d) => (_jsxs(View, { style: shared.card, children: [_jsxs(View, { style: styles.row, children: [_jsxs(View, { style: { flex: 1 }, children: [_jsx(Text, { style: styles.cardTitle, children: d.clients?.full_name ?? 'Clienta' }), _jsx(Text, { style: styles.cardSub, children: `Pendiente ${formatGs(d.remaining_amount_gs)} de ${formatGs(d.original_amount_gs)} · cada ${d.reminder_interval_days} días` })] }), _jsx(StatusBadge, { status: d.status })] }), _jsx(TouchableOpacity, { style: shared.button, onPress: () => { resetAmounts(); setPayDebtId(d.id); }, children: _jsx(Text, { style: shared.buttonText, children: "Registrar Abono" }) })] }, d.id))), (debts.data ?? []).length === 0 && !debts.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin deudas activas." }) : null, _jsx(Modal, { visible: !!finishing, transparent: true, animationType: "slide", onRequestClose: () => setFinishingId(null), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsxs(Text, { style: styles.cardTitle, children: ["Finalizar: ", finishing?.clients?.full_name ?? ''] }), _jsx(Text, { style: styles.cardSub, children: timeGs(finishing?.starts_at ?? new Date().toISOString()) }), _jsx(GsInput, { value: finishAmountText, onChangeGs: (n) => { setFinishAmount(n); setFinishAmountText(n ? String(n) : ''); }, autoFocus: true }), finishAmount <= 0 ? _jsx(Text, { style: styles.cardSub, children: "Ingres\u00E1 el monto cobrado en Gs. para cerrar la cita." }) : null, _jsx(TouchableOpacity, { style: [shared.button, { backgroundColor: colors.income }], disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishing.id, p_payment_status: 'paid', p_amount_gs: finishAmount }); setFinishingId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "Pag\u00F3 total" }) }), _jsx(TouchableOpacity, { style: shared.button, disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishing.id, p_payment_status: 'reminder', p_amount_gs: finishAmount }); setFinishingId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "Paga despu\u00E9s" }) }), _jsx(TouchableOpacity, { style: [shared.button, { backgroundColor: colors.expense }], disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishing.id, p_payment_status: 'debt', p_amount_gs: finishAmount }); setFinishingId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "No pag\u00F3 (Deuda)" }) }), _jsx(TouchableOpacity, { onPress: () => setFinishingId(null), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) }), _jsx(Modal, { visible: reminderModal, transparent: true, animationType: "slide", onRequestClose: () => setReminderModal(false), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: "Nuevo recordatorio de pago" }), (clients.data ?? []).slice(0, 8).map((c) => (_jsx(TouchableOpacity, { style: [styles.pill, reminderClientId === c.id && styles.pillActive], onPress: () => setReminderClientId(c.id), children: _jsx(Text, { children: c.nickname ?? c.full_name }) }, c.id))), _jsx(GsInput, { value: amountText, onChangeGs: (n) => { setAmount(n); setAmountText(n ? String(n) : ''); } }), _jsx(TextInputLight, { value: note, onChangeText: setNote, placeholder: "Nota (opcional)" }), _jsx(TouchableOpacity, { style: shared.button, disabled: !reminderClientId || amount <= 0 || createReminder.isPending, onPress: () => {
                                    createReminder.mutate({ client_id: reminderClientId, amount_gs: amount, note }, { onSuccess: () => { setReminderModal(false); setNote(''); setReminderClientId(''); resetAmounts(); } });
                                }, children: _jsx(Text, { style: shared.buttonText, children: "Guardar" }) }), _jsx(TouchableOpacity, { onPress: () => setReminderModal(false), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) }), _jsx(Modal, { visible: !!quickType, transparent: true, animationType: "slide", onRequestClose: () => { setQuickType(null); resetAmounts(); }, children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: quickType === 'income' ? 'Cobro rápido (ingreso real)' : 'Nuevo gasto' }), _jsx(GsInput, { value: amountText, onChangeGs: (n) => { setAmount(n); setAmountText(n ? String(n) : ''); }, autoFocus: true }), _jsx(Text, { style: styles.cardSub, children: "Se guardar\u00E1 con la fecha y hora exacta del dispositivo." }), _jsx(TouchableOpacity, { style: shared.button, disabled: amount <= 0 || registerTx.isPending, onPress: () => {
                                    registerTx.mutate({ type: quickType === 'income' ? 'income' : 'expense', amount_gs: amount, description: quickType === 'income' ? 'Cobro rápido' : 'Gasto rápido' }, { onSuccess: () => { setQuickType(null); resetAmounts(); } });
                                }, children: _jsx(Text, { style: shared.buttonText, children: "Guardar" }) }), _jsx(TouchableOpacity, { onPress: () => { setQuickType(null); resetAmounts(); }, children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) }), _jsx(Modal, { visible: !!payDebtId, transparent: true, animationType: "slide", onRequestClose: () => { setPayDebtId(null); resetAmounts(); }, children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: "Registrar abono" }), _jsx(GsInput, { value: amountText, onChangeGs: (n) => { setAmount(n); setAmountText(n ? String(n) : ''); }, autoFocus: true }), _jsx(TouchableOpacity, { style: shared.button, disabled: amount <= 0 || applyPayment.isPending, onPress: () => {
                                    applyPayment.mutate({ p_debt_id: payDebtId, p_amount_gs: amount }, { onSuccess: () => { setPayDebtId(null); resetAmounts(); } });
                                }, children: _jsx(Text, { style: shared.buttonText, children: "Aplicar abono" }) }), _jsx(TouchableOpacity, { onPress: () => { setPayDebtId(null); resetAmounts(); }, children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) })] }));
}
function QuickAction({ icon, label, onPress }) {
    return (_jsxs(TouchableOpacity, { style: styles.quickItem, onPress: onPress, children: [icon, _jsx(Text, { style: styles.quickLabel, children: label })] }));
}
function SectionTitle({ text, actionLabel, onAction }) {
    return (_jsxs(View, { style: styles.rowBetween, children: [_jsx(Text, { style: styles.section, children: text }), actionLabel && onAction ? (_jsx(TouchableOpacity, { onPress: onAction, children: _jsx(Text, { style: styles.link, children: actionLabel }) })) : null] }));
}
function TextInputLight({ value, onChangeText, placeholder }) {
    return (_jsx(TextInput, { style: styles.inputField, value: value, onChangeText: onChangeText, placeholder: placeholder, placeholderTextColor: colors.textMuted }));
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
