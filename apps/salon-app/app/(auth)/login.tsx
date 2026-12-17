import React, { useState } from 'react';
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

  return (
    <SafeAreaView style={styles.safe}>
      <View style={styles.hero}>
        <Text style={styles.brand}>SuBeauty</Text>
        <Text style={styles.tag}>Gestión del salón en Gs.</Text>
      </View>
      <View style={styles.form}>
        <TextInput style={styles.input} placeholder="Email" autoCapitalize="none" keyboardType="email-address" value={email} onChangeText={setEmail} />
        <TextInput style={styles.input} placeholder="Contraseña" secureTextEntry value={password} onChangeText={setPassword} />
        {error ? <Text style={styles.error}>{error}</Text> : null}
        <TouchableOpacity style={styles.button} disabled={signIn.isPending} onPress={() => signIn.mutate({ email, password })}>
          <Text style={styles.buttonText}>{signIn.isPending ? 'Ingresando...' : 'Ingresar'}</Text>
        </TouchableOpacity>
        <Link href="/(auth)/register">Crear cuenta nueva</Link>
      </View>
    </SafeAreaView>
  );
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
