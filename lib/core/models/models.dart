/// Tipos de dominio de SuBeautyAPP.
/// Montos *_gs siempre como int (Guaraníes sin decimales).

enum UserRole { admin, stylist, client }

enum AppointmentStatus { scheduled, completed, cancelled, noShow }

enum PaymentStatus { unpaid, paid, reminder, debt }

enum TransactionType { income, expense, transfer }
enum AccountType { cash, bank, card }

enum ReminderStatus { pending, paid, convertedToDebt }

enum DebtStatus { open, partial, paid }

class Profile {
  final String id;
  final String? fullName;
  final UserRole role;
  final String? phone;
  final String? pushToken;
  final bool isActive;

  const Profile({
    required this.id,
    this.fullName,
    required this.role,
    this.phone,
    this.pushToken,
    required this.isActive,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: m['full_name'] as String?,
        role: _roleFrom(m['role'] as String? ?? 'stylist'),
        phone: m['phone'] as String?,
        pushToken: m['push_token'] as String?,
        isActive: m['is_active'] as bool? ?? true,
      );

  static UserRole _roleFrom(String s) => switch (s) {
        'admin' => UserRole.admin,
        'client' => UserRole.client,
        _ => UserRole.stylist,
      };
}

class Client {
  final String id;
  final String? userId;
  final String fullName;
  final String? nickname;
  final String? phone;
  final String? notes;
  final String? hairNotes;
  final int pendingBalanceGs;

  const Client({
    required this.id,
    this.userId,
    required this.fullName,
    this.nickname,
    this.phone,
    this.notes,
    this.hairNotes,
    this.pendingBalanceGs = 0,
  });

  factory Client.fromMap(Map<String, dynamic> m) => Client(
        id: m['id'] as String,
        userId: m['user_id'] as String?,
        fullName: m['full_name'] as String,
        nickname: m['nickname'] as String?,
        phone: m['phone'] as String?,
        notes: m['notes'] as String?,
        hairNotes: m['hair_notes'] as String?,
        pendingBalanceGs: m['pending_balance_gs'] as int? ?? 0,
      );

  String get displayName => nickname ?? fullName;
}

class Service {
  final String id;
  final String name;
  final int durationMinutes;
  final int priceGs;
  final bool isActive;

  const Service({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.priceGs,
    required this.isActive,
  });

  factory Service.fromMap(Map<String, dynamic> m) => Service(
        id: m['id'] as String,
        name: m['name'] as String,
        durationMinutes: m['duration_minutes'] as int? ?? 30,
        priceGs: m['price_gs'] as int? ?? 0,
        isActive: m['is_active'] as bool? ?? true,
      );
}

class Appointment {
  final String id;
  final String clientId;
  final String? stylistId;
  final DateTime startsAt;
  final DateTime endsAt;
  final AppointmentStatus status;
  final PaymentStatus paymentStatus;
  final int totalAmountGs;
  final String? notes;
  final Client? client;

  const Appointment({
    required this.id,
    required this.clientId,
    this.stylistId,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.paymentStatus,
    required this.totalAmountGs,
    this.notes,
    this.client,
  });

  factory Appointment.fromMap(Map<String, dynamic> m) => Appointment(
        id: m['id'] as String,
        clientId: m['client_id'] as String,
        stylistId: m['stylist_id'] as String?,
        startsAt: DateTime.parse(m['starts_at'] as String),
        endsAt: DateTime.parse(m['ends_at'] as String),
        status: _apptStatusFrom(m['status'] as String? ?? 'scheduled'),
        paymentStatus: _payStatusFrom(m['payment_status'] as String? ?? 'unpaid'),
        totalAmountGs: m['total_amount_gs'] as int? ?? 0,
        notes: m['notes'] as String?,
        client: m['clients'] != null
            ? Client.fromMap(m['clients'] as Map<String, dynamic>)
            : null,
      );

  static AppointmentStatus _apptStatusFrom(String s) => switch (s) {
        'completed' => AppointmentStatus.completed,
        'cancelled' => AppointmentStatus.cancelled,
        'no_show' => AppointmentStatus.noShow,
        _ => AppointmentStatus.scheduled,
      };

  static PaymentStatus _payStatusFrom(String s) => switch (s) {
        'paid' => PaymentStatus.paid,
        'reminder' => PaymentStatus.reminder,
        'debt' => PaymentStatus.debt,
        _ => PaymentStatus.unpaid,
      };
}

class ExpenseCategory {
  final String id;
  final String name;
  final bool isDefault;

  const ExpenseCategory({required this.id, required this.name, required this.isDefault});

  factory ExpenseCategory.fromMap(Map<String, dynamic> m) => ExpenseCategory(
        id: m['id'] as String,
        name: m['name'] as String,
        isDefault: m['is_default'] as bool? ?? false,
      );
}

class Transaction {
  final String id;
  final TransactionType type;
  final int amountGs;
  final String? categoryId;
  final String? accountId;
  final String? toAccountId;
  final String? description;
  final String? tag;
  final DateTime deviceRecordedAt;
  final ExpenseCategory? category;
  final FinAccount? account;
  final FinAccount? toAccount;

  const Transaction({
    required this.id,
    required this.type,
    required this.amountGs,
    this.categoryId,
    this.accountId,
    this.toAccountId,
    this.description,
    this.tag,
    required this.deviceRecordedAt,
    this.category,
    this.account,
    this.toAccount,
  });

  factory Transaction.fromMap(Map<String, dynamic> m) => Transaction(
        id: m['id'] as String,
        type: switch (m['type'] as String? ?? 'expense') {
          'income' => TransactionType.income,
          'transfer' => TransactionType.transfer,
          _ => TransactionType.expense,
        },
        amountGs: m['amount_gs'] as int,
        categoryId: m['category_id'] as String?,
        accountId: m['account_id'] as String?,
        toAccountId: m['to_account_id'] as String?,
        description: m['description'] as String?,
        tag: m['tag'] as String?,
        deviceRecordedAt: DateTime.parse(m['device_recorded_at'] as String),
        category: m['expense_categories'] != null
            ? ExpenseCategory.fromMap(m['expense_categories'] as Map<String, dynamic>)
            : null,
        account: m['fin_accounts'] != null
            ? FinAccount.fromMap(m['fin_accounts'] as Map<String, dynamic>)
            : null,
        toAccount: m['fin_accounts_to'] != null
            ? FinAccount.fromMap(m['fin_accounts_to'] as Map<String, dynamic>)
            : null,
      );
}

class FinAccount {
  final String id;
  final String name;
  final AccountType type;
  final int balanceGs;

  const FinAccount({required this.id, required this.name, required this.type, required this.balanceGs});

  factory FinAccount.fromMap(Map<String, dynamic> m) => FinAccount(
        id: m['id'] as String,
        name: m['name'] as String,
        type: switch (m['type'] as String? ?? 'cash') {
          'bank' => AccountType.bank,
          'card' => AccountType.card,
          _ => AccountType.cash,
        },
        balanceGs: m['balance_gs'] as int? ?? 0,
      );

  String get icon => switch (type) {
        AccountType.cash => '💵',
        AccountType.bank => '🏦',
        AccountType.card => '💳',
      };
}

class FinNote {
  final String id;
  final String? title;
  final String? body;
  final DateTime date;

  const FinNote({required this.id, this.title, this.body, required this.date});

  factory FinNote.fromMap(Map<String, dynamic> m) => FinNote(
        id: m['id'] as String,
        title: m['title'] as String?,
        body: m['body'] as String?,
        date: DateTime.parse(m['date'] as String),
      );
}

class PaymentReminder {
  final String id;
  final String clientId;
  final String? appointmentId;
  final int amountGs;
  final String? note;
  final ReminderStatus status;
  final Client? client;

  const PaymentReminder({
    required this.id,
    required this.clientId,
    this.appointmentId,
    required this.amountGs,
    this.note,
    required this.status,
    this.client,
  });

  factory PaymentReminder.fromMap(Map<String, dynamic> m) => PaymentReminder(
        id: m['id'] as String,
        clientId: m['client_id'] as String,
        appointmentId: m['appointment_id'] as String?,
        amountGs: m['amount_gs'] as int,
        note: m['note'] as String?,
        status: _statusFrom(m['status'] as String? ?? 'pending'),
        client: m['clients'] != null
            ? Client.fromMap(m['clients'] as Map<String, dynamic>)
            : null,
      );

  static ReminderStatus _statusFrom(String s) => switch (s) {
        'paid' => ReminderStatus.paid,
        'converted_to_debt' => ReminderStatus.convertedToDebt,
        _ => ReminderStatus.pending,
      };
}

class Debt {
  final String id;
  final String clientId;
  final String? appointmentId;
  final int originalAmountGs;
  final int remainingAmountGs;
  final DebtStatus status;
  final int reminderIntervalDays;
  final Client? client;

  const Debt({
    required this.id,
    required this.clientId,
    this.appointmentId,
    required this.originalAmountGs,
    required this.remainingAmountGs,
    required this.status,
    required this.reminderIntervalDays,
    this.client,
  });

  factory Debt.fromMap(Map<String, dynamic> m) => Debt(
        id: m['id'] as String,
        clientId: m['client_id'] as String,
        appointmentId: m['appointment_id'] as String?,
        originalAmountGs: m['original_amount_gs'] as int,
        remainingAmountGs: m['remaining_amount_gs'] as int,
        status: _statusFrom(m['status'] as String? ?? 'open'),
        reminderIntervalDays: m['reminder_interval_days'] as int? ?? 3,
        client: m['clients'] != null
            ? Client.fromMap(m['clients'] as Map<String, dynamic>)
            : null,
      );

  static DebtStatus _statusFrom(String s) => switch (s) {
        'partial' => DebtStatus.partial,
        'paid' => DebtStatus.paid,
        _ => DebtStatus.open,
      };
}
