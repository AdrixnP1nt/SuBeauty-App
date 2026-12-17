import React, { useMemo, useState } from 'react';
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

const pad = (n: number) => String(n).padStart(2, '0');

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
  const [selectedServices, setSelectedServices] = useState<string[]>([]);
  const [notes, setNotes] = useState('');
  const [finishId, setFinishId] = useState<string | null>(null);
  const [finishAmount, setFinishAmount] = useState(0);
  const [finishAmountText, setFinishAmountText] = useState('');

  const dayClients = useClients(search);
  const finishAppt = appts.data?.find((a) => a.id === finishId) ?? null;
  const toggleService = (id: string) =>
    setSelectedServices((prev) => (prev.includes(id) ? prev.filter((s) => s !== id) : [...prev, id]));

  const bookAppointment = () => {
    const parts = hour.split(':').map((v) => parseInt(v, 10));
    const h = parts[0];
    const m = parts[1];
    const dur = Math.max(15, parseInt(durationMin || '30', 10));
    const starts = new Date(start);
    starts.setHours(typeof h === 'number' && Number.isFinite(h) ? h : 9, typeof m === 'number' && Number.isFinite(m) ? m : 0, 0, 0);
    const ends = new Date(starts.getTime() + dur * 60000);
    book.mutate(
      {
        p_client_id: clientId,
        p_stylist_id: profile?.id ?? '',
        p_starts_at: starts.toISOString(),
        p_ends_at: ends.toISOString(),
        p_service_ids: selectedServices,
        p_notes: notes || null,
      },
      {
        onSuccess: () => {
          setModal(false);
          setSelectedServices([]);
          setNotes('');
          setHour('09:00');
        },
      }
    );
  };

  return (
    <ScreenTemplate title="Agenda" subtitle="Turnos del salón">
      <View>
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8, paddingBottom: 4 }}>
          {Array.from({ length: 14 }).map((_, i) => {
            const d = new Date(start);
            d.setDate(d.getDate() - dayOffset + i);
            return (
              <TouchableOpacity key={i} style={[shared.chip, i === dayOffset && shared.chipActive]} onPress={() => setDayOffset(i)}>
                <Text style={[shared.chipText, i === dayOffset && { color: colors.white }]}>
                  {`${pad(d.getDate())}/${pad(d.getMonth() + 1)}`}
                </Text>
              </TouchableOpacity>
            );
          })}
        </ScrollView>
      </View>

      <TouchableOpacity style={shared.button} onPress={() => { setSearch(''); setClientId(''); setModal(true); }}>
        <Text style={shared.buttonText}>+ Agendar Turno</Text>
      </TouchableOpacity>

      {(appts.data ?? []).map((a) => (
        <View key={a.id} style={shared.card}>
          <View style={styles.row}>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardTitle}>{a.clients?.full_name ?? 'Clienta'}</Text>
              <Text style={styles.cardSub}>{`${timeGs(a.starts_at)} - ${timeGs(a.ends_at)} · ${formatGs(a.total_amount_gs)}`}</Text>
              {a.notes ? <Text style={styles.cardSub}>{a.notes}</Text> : null}
            </View>
            <StatusBadge status={a.status} />
          </View>
          {a.status === 'scheduled' ? (
            <TouchableOpacity style={shared.button} onPress={() => { setFinishAmount(a.total_amount_gs); setFinishAmountText(a.total_amount_gs ? String(a.total_amount_gs) : ''); setFinishId(a.id); }}>
              <Text style={shared.buttonText}>Finalizar / Cobrar</Text>
            </TouchableOpacity>
          ) : (
            <StatusBadge status={a.payment_status} />
          )}
        </View>
      ))}
      {(appts.data ?? []).length === 0 && !appts.isLoading ? <Text style={styles.empty}>Sin turnos para este día.</Text> : null}

      <Modal visible={modal} transparent animationType="slide" onRequestClose={() => setModal(false)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>Nuevo turno</Text>
            <TextInput style={styles.input} placeholder="Buscar clienta..." value={search} onChangeText={setSearch} placeholderTextColor={colors.textMuted} />
            <ScrollView style={{ maxHeight: 140 }} horizontal={false}>
              {(dayClients.data ?? []).slice(0, 20).map((c) => (
                <TouchableOpacity key={c.id} style={[styles.pill, clientId === c.id && styles.pillActive]} onPress={() => setClientId(c.id)}>
                  <Text>{`${c.full_name}${c.nickname ? ` (${c.nickname})` : ''}`}</Text>
                </TouchableOpacity>
              ))}
            </ScrollView>
            <View style={styles.rowGap}>
              <TextInput style={[styles.input, { flex: 1 }]} placeholder="HH:MM" value={hour} onChangeText={setHour} placeholderTextColor={colors.textMuted} />
              <TextInput style={[styles.input, { flex: 1 }]} placeholder="Duración (min)" keyboardType="numeric" value={durationMin} onChangeText={setDurationMin} placeholderTextColor={colors.textMuted} />
            </View>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
              {(services.data ?? []).map((s) => (
                <TouchableOpacity key={s.id} style={[shared.chip, selectedServices.includes(s.id) && shared.chipActive]} onPress={() => toggleService(s.id)}>
                  <Text style={[shared.chipText, selectedServices.includes(s.id) && { color: colors.white }]}>{s.name}</Text>
                </TouchableOpacity>
              ))}
            </ScrollView>
            <TextInput style={styles.input} placeholder="Notas (opcional)" value={notes} onChangeText={setNotes} placeholderTextColor={colors.textMuted} />
            <TouchableOpacity style={shared.button} disabled={!clientId || book.isPending} onPress={bookAppointment}>
              <Text style={shared.buttonText}>{book.isPending ? 'Agendando...' : 'Agendar'}</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setModal(false)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>

      <Modal visible={!!finishAppt} transparent animationType="slide" onRequestClose={() => setFinishId(null)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>Finalizar: {finishAppt?.clients?.full_name ?? ''}</Text>
            <GsInput value={finishAmountText} onChangeGs={(n) => { setFinishAmount(n); setFinishAmountText(n ? String(n) : ''); }} autoFocus />
            {finishAmount <= 0 ? <Text style={styles.cardSub}>Ingresá el monto en Gs. para cerrar la cita.</Text> : null}
            <TouchableOpacity
              style={[shared.button, { backgroundColor: colors.income }]}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishAppt!.id, p_payment_status: 'paid', p_amount_gs: finishAmount }); setFinishId(null); }}
            >
              <Text style={shared.buttonText}>Pagó total</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={shared.button}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishAppt!.id, p_payment_status: 'reminder', p_amount_gs: finishAmount }); setFinishId(null); }}
            >
              <Text style={shared.buttonText}>Paga después</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[shared.button, { backgroundColor: colors.expense }]}
              disabled={finishAmount <= 0 || complete.isPending}
              onPress={() => { complete.mutate({ p_appointment_id: finishAppt!.id, p_payment_status: 'debt', p_amount_gs: finishAmount }); setFinishId(null); }}
            >
              <Text style={shared.buttonText}>No pagó (Deuda)</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setFinishId(null)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>
    </ScreenTemplate>
  );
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
