import React from 'react';
import { StyleSheet, Text, TextInput, View } from 'react-native';
import { parseGsInput } from '@subeauty/shared';
import { colors } from '../theme';

interface GsInputProps {
  value: string;
  onChangeGs: (amount: number) => void;
  placeholder?: string;
  autoFocus?: boolean;
}

/** Input numérico gigante en Gs. (sin decimales, separador de miles con punto). */
export function GsInput({ value, onChangeGs, placeholder = '0', autoFocus }: GsInputProps) {
  return (
    <View style={styles.wrap}>
      <Text style={styles.prefix}>Gs.</Text>
      <TextInput
        style={styles.input}
        value={value}
        autoFocus={autoFocus}
        placeholder={placeholder}
        keyboardType="numeric"
        onChangeText={(t) => onChangeGs(parseGsInput(t))}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { flexDirection: 'row', alignItems: 'center', backgroundColor: colors.white, borderRadius: 16, borderWidth: 1, borderColor: colors.gold, paddingHorizontal: 16 },
  prefix: { fontSize: 20, fontWeight: '700', color: colors.gold, marginRight: 8 },
  input: { flex: 1, fontSize: 32, fontWeight: '700', color: colors.textDark, paddingVertical: 14 },
});
