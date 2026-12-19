import 'package:intl/intl.dart';

/// Formatea un monto en Guaraníes: Gs. 150.000
String formatGs(int amount) {
  final formatter = NumberFormat('#,###', 'es');
  // Paraguay usa punto como separador de miles
  final formatted = formatter.format(amount).replaceAll(',', '.');
  return 'Gs. $formatted';
}

/// Parsea un string de input (solo dígitos) a int.
int parseGsInput(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return 0;
  return int.parse(digits);
}
