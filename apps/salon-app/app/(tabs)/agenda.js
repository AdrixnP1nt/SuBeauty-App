import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useMemo, useState } from 'react';
import { Modal, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { formatGs } from '@subeauty/shared';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { StatusBadge } from '../../src/components/StatusBadge';
import { colors, shared } from '../../src/theme';
import { useMyProfile } from '../../src/hooks/useAuth';
import { useClients, useServices } from '../../src/hooks/useDirectory';
import { useBookAppointment, useCompleteAppointment, useAppointmentsForDay } from '../../src/hooks/useAppointments';
import { timeGs } from '../../src/utils/dateHelpers';
const pad = (n) => String(n).padStart(2, '0');
export default function AgendaScreen() {
    const { data: profile } = useMyProfile();
    const [dayOffset, setDayOffset] = useState(0);
    const { start, end } = useMemo(() => {
        const s = new Date(new Date().toLocaleString('en-US', { timeZone: 'America/Asuncion' }));
        s.setDate(s.getDate() + dayOffset);
        s.setHours(0, 0, 0, 0);
        const e = new Date(s);
        e.setDate(e.getDate() + 1);
        return { start: s, end: e };
    }, [dayOffset]);
    const appts = useAppointmentsForDay(start, end);
    const clients = useClients('');
    const services = useServices();
    const book = useBookAppointment();
    const complete = useCompleteAppointment();
    const [modal, setModal] = useState(false);
    const [search, setSearch] = useState('');
    const [clientId, setClientId] = useState('');
    const [hour, setHour] = useState('09:00');
    const [durationMin, setDurationMin] = useState('30');
    const [selectedServices, setSelectedServices] = useState([]);
    const [notes, setNotes] = useState('');
    const [finishId, setFinishId] = useState(null);
    const [finishAmount, setFinishAmount] = useState(0);
    const [finishAmountText, setFinishAmountText] = useState('');
    const dayClients = useClients(search);
    const finishAppt = appts.data?.find((a) => a.id === finishId) ?? null;
    const toggleService = (id) => setSelectedServices((prev) => (prev.includes(id) ? prev.filter((s) => s !== id) : [...prev, id]));
    const bookAppointment = () => {
        const parts = hour.split(':').map((v) => parseInt(v, 10));
        const h = parts[0];
        const m = parts[1];
        const dur = Math.max(15, parseInt(durationMin || '30', 10));
        const starts = new Date(start);
        starts.setHours(typeof h === 'number' && Number.isFinite(h) ? h : 9, typeof m === 'number' && Number.isFinite(m) ? m : 0, 0, 0);
        const ends = new Date(starts.getTime() + dur * 60000);
        book.mutate({
            p_client_id: clientId,
            p_stylist_id: profile?.id ?? '',
            p_starts_at: starts.toISOString(),
            p_ends_at: ends.toISOString(),
            p_service_ids: selectedServices,
            p_notes: notes || null,
        }, {
            onSuccess: () => {
                setModal(false);
                setSelectedServices([]);
                setNotes('');
                setHour('09:00');
            },
        });
    };
    return (_jsxs(ScreenTemplate, { title: "Agenda", subtitle: "Turnos del sal\u00F3n", children: [_jsx(View, { children: _jsx(ScrollView, { horizontal: true, showsHorizontalScrollIndicator: false, contentContainerStyle: { gap: 8, paddingBottom: 4 }, children: Array.from({ length: 14 }).map((_, i) => {
                        const d = new Date(start);
                        d.setDate(d.getDate() - dayOffset + i);
                        return (_jsx(TouchableOpacity, { style: [shared.chip, i === dayOffset && shared.chipActive], onPress: () => setDayOffset(i), children: _jsx(Text, { style: [shared.chipText, i === dayOffset && { color: colors.white }], children: `${pad(d.getDate())}/${pad(d.getMonth() + 1)}` }) }, i));
                    }) }) }), _jsx(TouchableOpacity, { style: shared.button, onPress: () => { setSearch(''); setClientId(''); setModal(true); }, children: _jsx(Text, { style: shared.buttonText, children: "+ Agendar Turno" }) }), (appts.data ?? []).map((a) => (_jsxs(View, { style: shared.card, children: [_jsxs(View, { style: styles.row, children: [_jsxs(View, { style: { flex: 1 }, children: [_jsx(Text, { style: styles.cardTitle, children: a.clients?.full_name ?? 'Clienta' }), _jsx(Text, { style: styles.cardSub, children: `${timeGs(a.starts_at)} - ${timeGs(a.ends_at)} · ${formatGs(a.total_amount_gs)}` }), a.notes ? _jsx(Text, { style: styles.cardSub, children: a.notes }) : null] }), _jsx(StatusBadge, { status: a.status })] }), a.status === 'scheduled' ? (_jsx(TouchableOpacity, { style: shared.button, onPress: () => { setFinishAmount(a.total_amount_gs); setFinishAmountText(a.total_amount_gs ? String(a.total_amount_gs) : ''); setFinishId(a.id); }, children: _jsx(Text, { style: shared.buttonText, children: "Finalizar / Cobrar" }) })) : (_jsx(StatusBadge, { status: a.payment_status }))] }, a.id))), (appts.data ?? []).length === 0 && !appts.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin turnos para este d\u00EDa." }) : null, _jsx(Modal, { visible: modal, transparent: true, animationType: "slide", onRequestClose: () => setModal(false), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: "Nuevo turno" }), _jsx(TextInput, { style: styles.input, placeholder: "Buscar clienta...", value: search, onChangeText: setSearch, placeholderTextColor: colors.textMuted }), _jsx(ScrollView, { style: { maxHeight: 140 }, horizontal: false, children: (dayClients.data ?? []).slice(0, 20).map((c) => (_jsx(TouchableOpacity, { style: [styles.pill, clientId === c.id && styles.pillActive], onPress: () => setClientId(c.id), children: _jsx(Text, { children: `${c.full_name}${c.nickname ? ` (${c.nickname})` : ''}` }) }, c.id))) }), _jsxs(View, { style: styles.rowGap, children: [_jsx(TextInput, { style: [styles.input, { flex: 1 }], placeholder: "HH:MM", value: hour, onChangeText: setHour, placeholderTextColor: colors.textMuted }), _jsx(TextInput, { style: [styles.input, { flex: 1 }], placeholder: "Duraci\u00F3n (min)", keyboardType: "numeric", value: durationMin, onChangeText: setDurationMin, placeholderTextColor: colors.textMuted })] }), _jsx(ScrollView, { horizontal: true, showsHorizontalScrollIndicator: false, contentContainerStyle: { gap: 8 }, children: (services.data ?? []).map((s) => (_jsx(TouchableOpacity, { style: [shared.chip, selectedServices.includes(s.id) && shared.chipActive], onPress: () => toggleService(s.id), children: _jsx(Text, { style: [shared.chipText, selectedServices.includes(s.id) && { color: colors.white }], children: s.name }) }, s.id))) }), _jsx(TextInput, { style: styles.input, placeholder: "Notas (opcional)", value: notes, onChangeText: setNotes, placeholderTextColor: colors.textMuted }), _jsx(TouchableOpacity, { style: shared.button, disabled: !clientId || book.isPending, onPress: bookAppointment, children: _jsx(Text, { style: shared.buttonText, children: book.isPending ? 'Agendando...' : 'Agendar' }) }), _jsx(TouchableOpacity, { onPress: () => setModal(false), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) }), _jsx(Modal, { visible: !!finishAppt, transparent: true, animationType: "slide", onRequestClose: () => setFinishId(null), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsxs(Text, { style: styles.cardTitle, children: ["Finalizar: ", finishAppt?.clients?.full_name ?? ''] }), _jsx(GsInput, { value: finishAmountText, onChangeGs: (n) => { setFinishAmount(n); setFinishAmountText(n ? String(n) : ''); }, autoFocus: true }), finishAmount <= 0 ? _jsx(Text, { style: styles.cardSub, children: "Ingres\u00E1 el monto en Gs. para cerrar la cita." }) : null, _jsx(TouchableOpacity, { style: [shared.button, { backgroundColor: colors.income }], disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishAppt.id, p_payment_status: 'paid', p_amount_gs: finishAmount }); setFinishId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "Pag\u00F3 total" }) }), _jsx(TouchableOpacity, { style: shared.button, disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishAppt.id, p_payment_status: 'reminder', p_amount_gs: finishAmount }); setFinishId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "Paga despu\u00E9s" }) }), _jsx(TouchableOpacity, { style: [shared.button, { backgroundColor: colors.expense }], disabled: finishAmount <= 0 || complete.isPending, onPress: () => { complete.mutate({ p_appointment_id: finishAppt.id, p_payment_status: 'debt', p_amount_gs: finishAmount }); setFinishId(null); }, children: _jsx(Text, { style: shared.buttonText, children: "No pag\u00F3 (Deuda)" }) }), _jsx(TouchableOpacity, { onPress: () => setFinishId(null), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) })] }));
}
const styles = StyleSheet.create({
    row: { flexDirection: 'row', alignItems: 'center' },
    rowGap: { flexDirection: 'row', gap: 8 },
    cardTitle: { fontSize: 16, fontWeight: '700', color: colors.textDark },
    cardSub: { fontSize: 13, color: colors.textMuted },
    empty: { color: colors.textMuted, textAlign: 'center' },
    link: { color: colors.gold, textAlign: 'center', marginTop: 8, fontWeight: '600' },
    modalBack: { flex: 1, backgroundColor: 'rgba(30,27,24,0.6)', justifyContent: 'flex-end' },
    modalCard: { backgroundColor: colors.cream, borderTopLeftRadius: 24, borderTopRightRadius: 24, padding: 20, gap: 12 },
    pill: { paddingHorizontal: 12, paddingVertical: 8, borderRadius: 12, backgroundColor: colors.white, borderWidth: 1, borderColor: colors.gold, marginBottom: 4 },
    pillActive: { backgroundColor: colors.gold },
    input: { backgroundColor: colors.white, borderRadius: 12, borderWidth: 1, borderColor: colors.gold, paddingHorizontal: 14, paddingVertical: 10, fontSize: 15, color: colors.textDark },
});
