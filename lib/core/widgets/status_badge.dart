import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  factory StatusBadge.appointment(AppointmentStatus s) => StatusBadge(
        label: switch (s) {
          AppointmentStatus.scheduled => 'Agendada',
          AppointmentStatus.completed => 'Atendida',
          AppointmentStatus.cancelled => 'Cancelada',
          AppointmentStatus.noShow => 'No vino',
        },
        color: switch (s) {
          AppointmentStatus.scheduled => AppColors.goldSoft,
          AppointmentStatus.completed => AppColors.income,
          AppointmentStatus.cancelled => AppColors.textMuted,
          AppointmentStatus.noShow => AppColors.expense,
        },
      );

  factory StatusBadge.payment(PaymentStatus s) => StatusBadge(
        label: switch (s) {
          PaymentStatus.paid => 'Pagada',
          PaymentStatus.unpaid => 'Sin cobrar',
          PaymentStatus.reminder => 'Pagará después',
          PaymentStatus.debt => 'Deuda',
        },
        color: switch (s) {
          PaymentStatus.paid => AppColors.income,
          PaymentStatus.unpaid => AppColors.textMuted,
          PaymentStatus.reminder => AppColors.goldSoft,
          PaymentStatus.debt => AppColors.expense,
        },
      );

  factory StatusBadge.debt(DebtStatus s) => StatusBadge(
        label: switch (s) {
          DebtStatus.open => 'Deuda abierta',
          DebtStatus.partial => 'Abono parcial',
          DebtStatus.paid => 'Saldada',
        },
        color: switch (s) {
          DebtStatus.open => AppColors.expense,
          DebtStatus.partial => AppColors.goldSoft,
          DebtStatus.paid => AppColors.income,
        },
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(32),
        border: Border.all(color: color.withAlpha(110), width: 1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: color,
        ),
      ),
    );
  }
}
