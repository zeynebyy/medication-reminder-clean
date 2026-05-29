// Shared app models for medications, reminders, interactions, and logs.

enum FrequencyType {
  daily('daily', 'Her Gün'),
  weekdays('weekdays', 'Hafta İçi'),
  custom('custom', 'Özel (Gün Seç)'),
  interval('interval', 'Aralıklı (X Günde Bir)'),
  asNeeded('as_needed', 'Gerektikçe');

  const FrequencyType(this.value, this.label);

  final String value;
  final String label;

  static FrequencyType fromValue(String value) {
    return FrequencyType.values.firstWhere(
      (item) => item.value == value,
      orElse: () => FrequencyType.daily,
    );
  }
}

enum InteractionSeverity {
  low('low', 'Dusuk'),
  moderate('moderate', 'Orta'),
  high('high', 'Yuksek'),
  unknown('unknown', 'Bilinmiyor');

  const InteractionSeverity(this.value, this.label);

  final String value;
  final String label;

  static InteractionSeverity fromValue(String value) {
    return InteractionSeverity.values.firstWhere(
      (item) => item.value == value,
      orElse: () => InteractionSeverity.unknown,
    );
  }
}

enum LogAction {
  taken('taken', 'Alindi'),
  skipped('skipped', 'Atlandi'),
  delayed('delayed', 'Gecikti');

  const LogAction(this.value, this.label);

  final String value;
  final String label;

  static LogAction fromValue(String value) {
    return LogAction.values.firstWhere(
      (item) => item.value == value,
      orElse: () => LogAction.taken,
    );
  }
}

class ReminderModel {
  const ReminderModel({
    required this.id,
    required this.medicationId,
    required this.reminderTime,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
    this.daysOfWeek,
    this.lastTriggeredAt,
    this.nextTriggerAt,
  });

  final int id;
  final int medicationId;
  final String reminderTime;
  final List<int>? daysOfWeek;
  final bool enabled;
  final DateTime? lastTriggeredAt;
  final DateTime? nextTriggerAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    return ReminderModel(
      id: json['id'] as int,
      medicationId: json['medication_id'] as int,
      reminderTime: json['reminder_time'] as String,
      daysOfWeek: (json['days_of_week'] as List<dynamic>?)
          ?.map((item) => item as int)
          .toList(),
      enabled: json['enabled'] as bool? ?? true,
      lastTriggeredAt: json['last_triggered_at'] == null
          ? null
          : DateTime.parse(json['last_triggered_at'] as String),
      nextTriggerAt: json['next_trigger_at'] == null
          ? null
          : DateTime.parse(json['next_trigger_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

class MedicationModel {
  const MedicationModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.startDate,
    required this.frequencyType,
    required this.frequencyInterval,
    required this.createdAt,
    required this.updatedAt,
    this.form,
    this.instructions,
    this.endDate,
    this.reminders = const [],
  });

  final int id;
  final int userId;
  final String name;
  final String dosage;
  final String? form;
  final String? instructions;
  final DateTime startDate;
  final DateTime? endDate;
  final FrequencyType frequencyType;
  final int frequencyInterval;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ReminderModel> reminders;

  factory MedicationModel.fromJson(Map<String, dynamic> json) {
    return MedicationModel(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      form: json['form'] as String?,
      instructions: json['instructions'] as String?,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: json['end_date'] == null
          ? null
          : DateTime.parse(json['end_date'] as String),
      frequencyType:
          FrequencyType.fromValue(json['frequency_type'] as String? ?? 'daily'),
      frequencyInterval: json['frequency_interval'] as int? ?? 1,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      reminders: (json['reminders'] as List<dynamic>? ?? [])
          .map((item) => ReminderModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  MedicationModel copyWith({
    String? name,
    String? dosage,
    String? form,
    String? instructions,
    DateTime? startDate,
    DateTime? endDate,
    FrequencyType? frequencyType,
    int? frequencyInterval,
    List<ReminderModel>? reminders,
  }) {
    return MedicationModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      form: form ?? this.form,
      instructions: instructions ?? this.instructions,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyInterval: frequencyInterval ?? this.frequencyInterval,
      createdAt: createdAt,
      updatedAt: updatedAt,
      reminders: reminders ?? this.reminders,
    );
  }
}

class InteractionWarningModel {
  const InteractionWarningModel({
    required this.id,
    required this.medicationA,
    required this.medicationB,
    required this.severity,
    required this.message,
    required this.checkedAt,
    this.source,
  });

  final int id;
  final String medicationA;
  final String medicationB;
  final InteractionSeverity severity;
  final String message;
  final String? source;
  final DateTime checkedAt;

  factory InteractionWarningModel.fromJson(Map<String, dynamic> json) {
    return InteractionWarningModel(
      id: json['id'] as int,
      medicationA: json['medication_a'] as String,
      medicationB: json['medication_b'] as String,
      severity: InteractionSeverity.fromValue(
        json['severity'] as String? ?? 'unknown',
      ),
      message: json['message'] as String,
      source: json['source'] as String?,
      checkedAt: DateTime.parse(json['checked_at'] as String),
    );
  }
}

class MedicationLogModel {
  const MedicationLogModel({
    required this.id,
    required this.medicationId,
    required this.scheduledTime,
    required this.action,
    required this.actionTime,
    this.notes,
  });

  final int id;
  final int medicationId;
  final DateTime scheduledTime;
  final LogAction action;
  final DateTime actionTime;
  final String? notes;

  factory MedicationLogModel.fromJson(Map<String, dynamic> json) {
    return MedicationLogModel(
      id: json['id'] as int? ?? 0,
      medicationId: json['medication_id'] as int? ?? 0,
      scheduledTime: json['scheduled_time'] != null 
          ? DateTime.parse(json['scheduled_time'] as String)
          : DateTime.now(),
      action: LogAction.fromValue(json['action'] as String? ?? 'taken'),
      actionTime: json['action_time'] != null
          ? DateTime.parse(json['action_time'] as String)
          : DateTime.now(),
      notes: json['notes'] as String?,
    );
  }
}

class DailySummaryModel {
  const DailySummaryModel({
    required this.date,
    required this.totalMedications,
    required this.taken,
    required this.skipped,
    required this.pending,
  });

  final DateTime date;
  final int totalMedications;
  final int taken;
  final int skipped;
  final int pending;

  factory DailySummaryModel.fromJson(Map<String, dynamic> json) {
    return DailySummaryModel(
      date: json['date'] != null 
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      totalMedications: json['total_medications'] as int? ?? 0,
      taken: json['taken'] as int? ?? 0,
      skipped: json['skipped'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
    );
  }
}
