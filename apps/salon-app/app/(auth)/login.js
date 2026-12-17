import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useState } from 'react';
import { Link } from 'expo-router';
import { StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { colors } from '../../src/theme';
import { useSignIn } from '../../src/hooks/useAuth';
export default function LoginScreen() {
    const [email, setEmail] = useState('');
    const [password, setPassword] = useState('');
    const signIn = useSignIn();
    const error = signIn.error instanceof Error ? signIn.error.message : null;
    return (_jsxs(SafeAreaView, { style: styles.safe, children: [_jsxs(View, { style: styles.hero, children: [_jsx(Text, { style: styles.brand, children: "SuBeauty" }), _jsx(Text, { style: styles.tag, children: "Gesti\u00F3n del sal\u00F3n en Gs." })] }), _jsxs(View, { style: styles.form, children: [_jsx(TextInput, { style: styles.input, placeholder: "Email", autoCapitalize: "none", keyboardType: "email-address", value: email, onChangeText: setEmail }), _jsx(TextInput, { style: styles.input, placeholder: "Contrase\u00F1a", secureTextEntry: true, value: password, onChangeText: setPassword }), error ? _jsx(Text, { style: styles.error, children: error }) : null, _jsx(TouchableOpacity, { style: styles.button, disabled: signIn.isPending, onPress: () => signIn.mutate({ email, password }), children: _jsx(Text, { style: styles.buttonText, children: signIn.isPending ? 'Ingresando...' : 'Ingresar' }) }), _jsx(Link, { href: "/(auth)/register", children: "Crear cuenta nueva" })] })] }));
}
const styles = StyleSheet.create({
    safe: { flex: 1, backgroundColor: colors.cream },
    hero: { backgroundColor: colors.carbon, paddingVertical: 48, paddingHorizontal: 24, borderBottomLeftRadius: 24, borderBottomRightRadius: 24 },
    brand: { fontSize: 34, fontWeight: '800', color: colors.gold },
    tag: { color: colors.white, marginTop: 4, opacity: 0.8 },
    form: { padding: 24, gap: 12 },
    input: { backgroundColor: colors.white, borderRadius: 12, paddingHorizontal: 16, paddingVertical: 14, borderWidth: 1, borderColor: colors.gold, fontSize: 16 },
    button: { backgroundColor: colors.gold, borderRadius: 12, paddingVertical: 14, alignItems: 'center' },
    buttonText: { color: colors.white, fontWeight: '700' },
    link: { color: colors.gold, textAlign: 'center', marginTop: 8, fontWeight: '600' },
    error: { color: colors.expense, fontSize: 12 },
});
