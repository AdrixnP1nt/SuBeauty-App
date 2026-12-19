import 'package:flutter_test/flutter_test.dart';
import 'package:subeauty/core/models/models.dart';
import 'package:subeauty/core/services/local_notification_service.dart';

Appointment _makeAppt({
  required String id,
  required DateTime startsAt,
  required String clientName,
  AppointmentStatus status = AppointmentStatus.scheduled,
}) =>
    Appointment(
      id: id,
      clientId: 'c-$id',
      startsAt: startsAt,
      endsAt: startsAt.add(const Duration(minutes: 30)),
      status: status,
      paymentStatus: PaymentStatus.unpaid,
      totalAmountGs: 50000,
      client: Client(id: 'c-$id', fullName: clientName),
    );

void main() {
  group('computeDailyScheduleSlots', () {
    test('incluye hoy si es antes de las 07:30', () {
      final now = DateTime(2026, 12, 21, 6, 45);
      final slots = computeDailyScheduleSlots(now, days: 3);
      expect(slots.length, 3);
      expect(slots.first, DateTime(2026, 12, 21, 7, 30));
      expect(slots.last, DateTime(2026, 12, 23, 7, 30));
    });

    test('salta a mañana si ya pasó las 07:30', () {
      final now = DateTime(2026, 12, 21, 7, 30);
      final slots = computeDailyScheduleSlots(now, days: 7);
      expect(slots.length, 7);
      expect(slots.first, DateTime(2026, 12, 22, 7, 30));
      expect(slots.last, DateTime(2026, 12, 28, 7, 30));
    });
  });

  group('buildDailyAgendaPayload', () {
    test('formatea día sin clientas agendadas', () {
      final day = DateTime(2026, 12, 21);
      final payload = buildDailyAgendaPayload(day, const []);
      expect(payload.title, 'HOY LUNES 21/12/2026 - Agendas');
      expect(
        payload.body,
        'HOY LUNES 21/12/2026 - Agendas\nClientas:\n    Sin clientas agendadas hoy',
      );
    });

    test('ordena citas scheduled y excluye canceladas y de otros días', () {
      final day = DateTime(2026, 12, 21);
      final appts = [
        _makeAppt(
          id: '1',
          startsAt: DateTime(2026, 12, 21, 14, 0),
          clientName: 'María López',
        ),
        _makeAppt(
          id: '2',
          startsAt: DateTime(2026, 12, 21, 9, 30),
          clientName: 'Ana Gómez',
        ),
        _makeAppt(
          id: '3',
          startsAt: DateTime(2026, 12, 21, 10, 0),
          clientName: 'Cancelada',
          status: AppointmentStatus.cancelled,
        ),
        _makeAppt(
          id: '4',
          startsAt: DateTime(2026, 12, 22, 9, 0),
          clientName: 'Otro Día',
        ),
      ];
      final payload = buildDailyAgendaPayload(day, appts);
      expect(
        payload.body,
        'HOY LUNES 21/12/2026 - Agendas\nClientas:\n    Ana Gómez - horario 09:30\n    María López - horario 14:00',
      );
    });
  });
}
