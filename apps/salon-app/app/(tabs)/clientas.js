import { jsx as _jsx, jsxs as _jsxs, Fragment as _Fragment } from "react/jsx-runtime";
import { useState } from 'react';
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
    const [tab, setTab] = useState('clients');
    const [clientModal, setClientModal] = useState(false);
    const [serviceModal, setServiceModal] = useState(false);
    const [cName, setCName] = useState('');
    const [cNick, setCNick] = useState('');
    const [cPhone, setCPhone] = useState('');
    const [cNotes, setCNotes] = useState('');
    const [cId, setCId] = useState(null);
    const [sName, setSName] = useState('');
    const [sPrice, setSPrice] = useState(0);
    const [sPriceText, setSPriceText] = useState('');
    const [sDuration, setSDuration] = useState('30');
    const [sId, setSId] = useState(null);
    const openClient = (c) => {
        setCId(c?.id ?? null);
        setCName(c?.full_name ?? '');
        setCNick(c?.nickname ?? '');
        setCPhone(c?.phone ?? '');
        setCNotes(c?.notes ?? '');
        setClientModal(true);
    };
    const openService = (s) => {
        setSId(s?.id ?? null);
        setSName(s?.name ?? '');
        setSPrice(s?.price_gs ?? 0);
        setSPriceText(s ? String(s.price_gs) : '');
        setSDuration(s ? String(s.duration_minutes) : '30');
        setServiceModal(true);
    };
    return (_jsxs(ScreenTemplate, { title: isAdmin ? 'Clientas / Admin' : 'Clientas', subtitle: isAdmin ? 'Panel de administración' : 'Fichas creadas por la administradora', children: [_jsxs(View, { style: styles.rowGap, children: [_jsx(TouchableOpacity, { style: [shared.chip, tab === 'clients' && shared.chipActive], onPress: () => setTab('clients'), children: _jsx(Text, { style: [shared.chipText, tab === 'clients' && { color: colors.white }], children: "Clientas" }) }), _jsx(TouchableOpacity, { style: [shared.chip, tab === 'services' && shared.chipActive], onPress: () => setTab('services'), children: _jsx(Text, { style: [shared.chipText, tab === 'services' && { color: colors.white }], children: "Servicios" }) })] }), tab === 'clients' ? (_jsxs(_Fragment, { children: [_jsx(TextInput, { style: styles.input, placeholder: "Buscar clienta...", value: search, onChangeText: setSearch, placeholderTextColor: colors.textMuted }), isAdmin ? (_jsx(TouchableOpacity, { style: shared.button, onPress: () => openClient(), children: _jsx(Text, { style: shared.buttonText, children: "+ Nueva clienta" }) })) : null, (clients.data ?? []).map((c) => (_jsxs(View, { style: shared.card, children: [_jsxs(Text, { style: styles.cardTitle, children: [c.full_name, c.nickname ? ` (${c.nickname})` : ''] }), c.phone ? _jsx(Text, { style: styles.cardSub, children: c.phone }) : null, c.notes ? _jsx(Text, { style: styles.cardSub, children: c.notes }) : null, isAdmin ? (_jsx(TouchableOpacity, { style: styles.editLink, onPress: () => openClient(c), children: _jsx(Text, { style: styles.link, children: "Editar ficha" }) })) : null] }, c.id))), (clients.data ?? []).length === 0 && !clients.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin clientas cargadas." }) : null] })) : (_jsxs(_Fragment, { children: [isAdmin ? (_jsx(TouchableOpacity, { style: shared.button, onPress: () => openService(), children: _jsx(Text, { style: shared.buttonText, children: "+ Nuevo servicio" }) })) : null, (services.data ?? []).map((s) => (_jsxs(View, { style: shared.card, children: [_jsxs(View, { style: styles.rowBetween, children: [_jsx(Text, { style: styles.cardTitle, children: s.name }), _jsx(Text, { style: styles.cardSub, children: `${s.duration_minutes} min · ${formatGs(s.price_gs)}` })] }), isAdmin ? (_jsx(TouchableOpacity, { style: styles.editLink, onPress: () => openService(s), children: _jsx(Text, { style: styles.link, children: "Editar servicio" }) })) : null] }, s.id))), (services.data ?? []).length === 0 && !services.isLoading ? _jsx(Text, { style: styles.empty, children: "Sin servicios cargados." }) : null] })), _jsx(TouchableOpacity, { style: [shared.button, { backgroundColor: colors.carbonSoft, marginTop: 16 }], onPress: () => void signOut.mutate(), children: _jsx(Text, { style: shared.buttonText, children: "Cerrar sesi\u00F3n" }) }), _jsx(Modal, { visible: clientModal, transparent: true, animationType: "slide", onRequestClose: () => setClientModal(false), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: cId ? 'Editar clienta' : 'Nueva clienta' }), _jsx(TextInput, { style: styles.input, placeholder: "Nombre y apellido", value: cName, onChangeText: setCName, placeholderTextColor: colors.textMuted }), _jsx(TextInput, { style: styles.input, placeholder: "Apodo (opcional)", value: cNick, onChangeText: setCNick, placeholderTextColor: colors.textMuted }), _jsx(TextInput, { style: styles.input, placeholder: "Tel\u00E9fono (opcional)", keyboardType: "phone-pad", value: cPhone, onChangeText: setCPhone, placeholderTextColor: colors.textMuted }), _jsx(TextInput, { style: styles.input, placeholder: "Notas (opcional)", value: cNotes, onChangeText: setCNotes, placeholderTextColor: colors.textMuted }), _jsx(TouchableOpacity, { style: shared.button, disabled: !cName.trim() || upsertClient.isPending, onPress: () => upsertClient.mutate({ id: cId ?? undefined, full_name: cName.trim(), nickname: cNick || null, phone: cPhone || null, notes: cNotes || null }, { onSuccess: () => setClientModal(false) }), children: _jsx(Text, { style: shared.buttonText, children: "Guardar" }) }), _jsx(TouchableOpacity, { onPress: () => setClientModal(false), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) }), _jsx(Modal, { visible: serviceModal, transparent: true, animationType: "slide", onRequestClose: () => setServiceModal(false), children: _jsx(View, { style: styles.modalBack, children: _jsxs(View, { style: styles.modalCard, children: [_jsx(Text, { style: styles.cardTitle, children: sId ? 'Editar servicio' : 'Nuevo servicio' }), _jsx(TextInput, { style: styles.input, placeholder: "Nombre del servicio", value: sName, onChangeText: setSName, placeholderTextColor: colors.textMuted }), _jsx(GsInput, { value: sPriceText, onChangeGs: (n) => { setSPrice(n); setSPriceText(n ? String(n) : ''); } }), _jsx(TextInput, { style: styles.input, placeholder: "Duraci\u00F3n en minutos", keyboardType: "numeric", value: sDuration, onChangeText: setSDuration, placeholderTextColor: colors.textMuted }), _jsx(TouchableOpacity, { style: shared.button, disabled: !sName.trim() || sPrice <= 0 || upsertService.isPending, onPress: () => upsertService.mutate({ id: sId ?? undefined, name: sName.trim(), price_gs: sPrice, duration_minutes: Math.max(15, parseInt(sDuration || '30', 10)) }, { onSuccess: () => setServiceModal(false) }), children: _jsx(Text, { style: shared.buttonText, children: "Guardar" }) }), _jsx(TouchableOpacity, { onPress: () => setServiceModal(false), children: _jsx(Text, { style: styles.link, children: "Cancelar" }) })] }) }) })] }));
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
