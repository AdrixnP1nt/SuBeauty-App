import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useState } from 'react';
import { StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { colors } from '../../src/theme';
import { useSignUp } from '../../src/hooks/useAuth';
export default function RegisterScreen() {
    const [fullName, setFullName] = useState('');
    const [phone, setPhone] = useState('');
    const [email, setEmail] = useState('');
    const [password, setPassword] = useState('');
    const signUp = useSignUp();
    const error = signUp.error instanceof Error ? signUp.error.message : null;
    return (_jsx(SafeAreaView, { style: styles.safe, children: _jsxs(View, { style: styles.form, children: [_jsx(Text, { style: styles.title, children: "Crear cuenta" }), _jsx(TextInput, { style: styles.input, placeholder: "Nombre y apellido", value: fullName, onChangeText: setFullName }), _jsx(TextInput, { style: styles.input, placeholder: "Tel\u00E9fono (opcional)", keyboardType: "phone-pad", value: phone, onChangeText: setPhone }), _jsx(TextInput, { style: styles.input, placeholder: "Email", autoCapitalize: "none", keyboardType: "email-address", value: email, onChangeText: setEmail }), _jsx(TextInput, { style: styles.input, placeholder: "Contrase\u00F1a", secureTextEntry: true, value: password, onChangeText: setPassword }), error ? _jsx(Text, { style: styles.error, children: error }) : null, _jsx(TouchableOpacity, { style: styles.button, disabled: signUp.isPending, onPress: () => signUp.mutate({ email, password, full_name: fullName, phone }), children: _jsx(Text, { style: styles.buttonText, children: signUp.isPending ? 'Creando...' : 'Registrarme' }) })] }) }));
}
const styles = StyleSheet.create({
    safe: { flex: 1, backgroundColor: colors.cream },
    form: { padding: 24, gap: 12 },
    title: { fontSize: 26, fontWeight: '800', color: colors.textDark, marginBottom: 8 },
    input: { backgroundColor: colors.white, borderRadius: 12, paddingHorizontal: 16, paddingVertical: 14, borderWidth: 1, borderColor: colors.gold, fontSize: 16 },
    button: { backgroundColor: colors.gold, borderRadius: 12, paddingVertical: 14, alignItems: 'center', marginTop: 8 },
    buttonText: { color: colors.white, fontWeight: '700' },
    error: { color: colors.expense, fontSize: 12 },
});
