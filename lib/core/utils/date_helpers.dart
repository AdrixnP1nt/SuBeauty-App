import 'package:intl/intl.dart';

const _tz = 'America/Asuncion';

final _days = ['DOMINGO', 'LUNES', 'MARTES', 'MIÉRCOLES', 'JUEVES', 'VIERNES', 'SÁBADO'];

String formatTime(DateTime dt) => DateFormat('HH:mm').format(dt.toLocal());

String formatDate(DateTime dt) => DateFormat('dd/MM/yyyy').format(dt.toLocal());

String formatDailyAgendaTitle(DateTime dt) {
  final local = dt.toLocal();
  return 'HOY ${_days[local.weekday % 7]} ${formatDate(local)} - Agendas';
}

String formatDailyAgendaBody({
  required DateTime date,
  required List<Map<String, String>> appointments,
}) {
  final title = formatDailyAgendaTitle(date);
  if (appointments.isEmpty) {
    return '$title\nClientas:\n    Sin clientas agendadas hoy';
  }
  final lines = appointments
      .map((a) => '    ${a['name']} - horario ${a['time']}')
      .join('\n');
  return '$title\nClientas:\n$lines';
}

DateTime startOfDay(DateTime dt) {
  final l = dt.toLocal();
  return DateTime(l.year, l.month, l.day);
}

DateTime endOfDay(DateTime dt) => startOfDay(dt).add(const Duration(days: 1));
