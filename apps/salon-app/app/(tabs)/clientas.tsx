import React, { useState } from 'react';
import { Modal, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { formatGs } from '@subeauty/shared';
import { ScreenTemplate } from '../../src/components/ScreenTemplate';
import { GsInput } from '../../src/components/GsInput';
import { colors, shared } from '../../src/theme';
import { useMyProfile, useSignOut } from '../../src/hooks/useAuth';
import { useClients, useServices, useUpsertClient, useUpsertService } from '../../src/hooks/useDirectory';

export default function ClientasScreen() {
  const { data: profile } = useMyProfile();
  const isAdmin = profile?.role === 'admin';
  const signOut = useSignOut();

  const [search, setSearch] = useState('');
  const clients = useClients(search);
  const services = useServices();
  const upsertClient = useUpsertClient();
  const upsertService = useUpsertService();

  const [tab, setTab] = useState<'clients' | 'services'>('clients');
  const [clientModal, setClientModal] = useState(false);
  const [serviceModal, setServiceModal] = useState(false);
  const [cName, setCName] = useState('');
  const [cNick, setCNick] = useState('');
  const [cPhone, setCPhone] = useState('');
  const [cNotes, setCNotes] = useState('');
  const [cId, setCId] = useState<string | null>(null);
  const [sName, setSName] = useState('');
  const [sPrice, setSPrice] = useState(0);
  const [sPriceText, setSPriceText] = useState('');
  const [sDuration, setSDuration] = useState('30');
  const [sId, setSId] = useState<string | null>(null);

  const openClient = (c?: { id: string; full_name: string; nickname: string | null; phone: string | null; notes: string | null }) => {
    setCId(c?.id ?? null);
    setCName(c?.full_name ?? '');
    setCNick(c?.nickname ?? '');
    setCPhone(c?.phone ?? '');
    setCNotes(c?.notes ?? '');
    setClientModal(true);
  };

  const openService = (s?: { id: string; name: string; price_gs: number; duration_minutes: number }) => {
    setSId(s?.id ?? null);
    setSName(s?.name ?? '');
    setSPrice(s?.price_gs ?? 0);
    setSPriceText(s ? String(s.price_gs) : '');
    setSDuration(s ? String(s.duration_minutes) : '30');
    setServiceModal(true);
  };

  return (
    <ScreenTemplate title={isAdmin ? 'Clientas / Admin' : 'Clientas'} subtitle={isAdmin ? 'Panel de administración' : 'Fichas creadas por la administradora'}>
      <View style={styles.rowGap}>
        <TouchableOpacity style={[shared.chip, tab === 'clients' && shared.chipActive]} onPress={() => setTab('clients')}>
          <Text style={[shared.chipText, tab === 'clients' && { color: colors.white }]}>Clientas</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[shared.chip, tab === 'services' && shared.chipActive]} onPress={() => setTab('services')}>
          <Text style={[shared.chipText, tab === 'services' && { color: colors.white }]}>Servicios</Text>
        </TouchableOpacity>
      </View>

      {tab === 'clients' ? (
        <>
          <TextInput style={styles.input} placeholder="Buscar clienta..." value={search} onChangeText={setSearch} placeholderTextColor={colors.textMuted} />
          {isAdmin ? (
            <TouchableOpacity style={shared.button} onPress={() => openClient()}>
              <Text style={shared.buttonText}>+ Nueva clienta</Text>
            </TouchableOpacity>
          ) : null}
          {(clients.data ?? []).map((c) => (
            <View key={c.id} style={shared.card}>
              <Text style={styles.cardTitle}>{c.full_name}{c.nickname ? ` (${c.nickname})` : ''}</Text>
              {c.phone ? <Text style={styles.cardSub}>{c.phone}</Text> : null}
              {c.notes ? <Text style={styles.cardSub}>{c.notes}</Text> : null}
              {isAdmin ? (
                <TouchableOpacity style={styles.editLink} onPress={() => openClient(c)}>
                  <Text style={styles.link}>Editar ficha</Text>
                </TouchableOpacity>
              ) : null}
            </View>
          ))}
          {(clients.data ?? []).length === 0 && !clients.isLoading ? <Text style={styles.empty}>Sin clientas cargadas.</Text> : null}
        </>
      ) : (
        <>
          {isAdmin ? (
            <TouchableOpacity style={shared.button} onPress={() => openService()}>
              <Text style={shared.buttonText}>+ Nuevo servicio</Text>
            </TouchableOpacity>
          ) : null}
          {(services.data ?? []).map((s) => (
            <View key={s.id} style={shared.card}>
              <View style={styles.rowBetween}>
                <Text style={styles.cardTitle}>{s.name}</Text>
                <Text style={styles.cardSub}>{`${s.duration_minutes} min · ${formatGs(s.price_gs)}`}</Text>
              </View>
              {isAdmin ? (
                <TouchableOpacity style={styles.editLink} onPress={() => openService(s)}>
                  <Text style={styles.link}>Editar servicio</Text>
                </TouchableOpacity>
              ) : null}
            </View>
          ))}
          {(services.data ?? []).length === 0 && !services.isLoading ? <Text style={styles.empty}>Sin servicios cargados.</Text> : null}
        </>
      )}

      <TouchableOpacity style={[shared.button, { backgroundColor: colors.carbonSoft, marginTop: 16 }]} onPress={() => void signOut.mutate()}>
        <Text style={shared.buttonText}>Cerrar sesión</Text>
      </TouchableOpacity>

      <Modal visible={clientModal} transparent animationType="slide" onRequestClose={() => setClientModal(false)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>{cId ? 'Editar clienta' : 'Nueva clienta'}</Text>
            <TextInput style={styles.input} placeholder="Nombre y apellido" value={cName} onChangeText={setCName} placeholderTextColor={colors.textMuted} />
            <TextInput style={styles.input} placeholder="Apodo (opcional)" value={cNick} onChangeText={setCNick} placeholderTextColor={colors.textMuted} />
            <TextInput style={styles.input} placeholder="Teléfono (opcional)" keyboardType="phone-pad" value={cPhone} onChangeText={setCPhone} placeholderTextColor={colors.textMuted} />
            <TextInput style={styles.input} placeholder="Notas (opcional)" value={cNotes} onChangeText={setCNotes} placeholderTextColor={colors.textMuted} />
            <TouchableOpacity
              style={shared.button}
              disabled={!cName.trim() || upsertClient.isPending}
              onPress={() =>
                upsertClient.mutate(
                  { id: cId ?? undefined, full_name: cName.trim(), nickname: cNick || null, phone: cPhone || null, notes: cNotes || null },
                  { onSuccess: () => setClientModal(false) }
                )
              }
            >
              <Text style={shared.buttonText}>Guardar</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setClientModal(false)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>

      <Modal visible={serviceModal} transparent animationType="slide" onRequestClose={() => setServiceModal(false)}>
        <View style={styles.modalBack}>
          <View style={styles.modalCard}>
            <Text style={styles.cardTitle}>{sId ? 'Editar servicio' : 'Nuevo servicio'}</Text>
            <TextInput style={styles.input} placeholder="Nombre del servicio" value={sName} onChangeText={setSName} placeholderTextColor={colors.textMuted} />
            <GsInput value={sPriceText} onChangeGs={(n) => { setSPrice(n); setSPriceText(n ? String(n) : ''); }} />
            <TextInput style={styles.input} placeholder="Duración en minutos" keyboardType="numeric" value={sDuration} onChangeText={setSDuration} placeholderTextColor={colors.textMuted} />
            <TouchableOpacity
              style={shared.button}
              disabled={!sName.trim() || sPrice <= 0 || upsertService.isPending}
              onPress={() =>
                upsertService.mutate(
                  { id: sId ?? undefined, name: sName.trim(), price_gs: sPrice, duration_minutes: Math.max(15, parseInt(sDuration || '30', 10)) },
                  { onSuccess: () => setServiceModal(false) }
                )
              }
            >
              <Text style={shared.buttonText}>Guardar</Text>
            </TouchableOpacity>
            <TouchableOpacity onPress={() => setServiceModal(false)}><Text style={styles.link}>Cancelar</Text></TouchableOpacity>
          </View>
        </View>
      </Modal>
    </ScreenTemplate>
  );
}

const styles = StyleSheet.create({
  rowGap: { flexDirection: 'row', gap: 8 },
  rowBetween: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  cardTitle: { fontSize: 16, fontWeight: '700', color: colors.textDark },
  cardSub: { fontSize: 13, color: colors.textMuted },
  empty: { color: colors.textMuted, textAlign: 'center' },
  link: { color: colors.gold, fontWeight: '600' },
  editLink: { alignSelf: 'flex-start' },
  input: { backgroundColor: colors.white, borderRadius: 12, borderWidth: 1, borderColor: colors.gold, paddingHorizontal: 14, paddingVertical: 10, fontSize: 15, color: colors.textDark },
  modalBack: { flex: 1, backgroundColor: 'rgba(30,27,24,0.6)', justifyContent: 'flex-end' },
  modalCard: { backgroundColor: colors.cream, borderTopLeftRadius: 24, borderTopRightRadius: 24, padding: 20, gap: 12 },
});
