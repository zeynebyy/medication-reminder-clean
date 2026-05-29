import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/notifications/alarm_service.dart';
import '../../data/medication_remote_datasource.dart';

final medicationRemoteDataSourceProvider =
    Provider<MedicationRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MedicationRemoteDataSource(apiClient);
});

final medicationProvider =
    StateNotifierProvider<MedicationNotifier, MedicationState>((ref) {
  final remoteDataSource = ref.watch(medicationRemoteDataSourceProvider);
  final alarmService = ref.watch(alarmServiceProvider);
  return MedicationNotifier(remoteDataSource, alarmService);
});

class MedicationState {
  const MedicationState({
    this.medications = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.hasLoaded = false,
  });

  final List<MedicationModel> medications;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final bool hasLoaded;

  MedicationState copyWith({
    List<MedicationModel>? medications,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool? hasLoaded,
  }) {
    return MedicationState(
      medications: medications ?? this.medications,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error,
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

class MedicationNotifier extends StateNotifier<MedicationState> {
  MedicationNotifier(this._remoteDataSource, this._alarmService)
      : super(const MedicationState());

  final MedicationRemoteDataSource _remoteDataSource;
  final AlarmService _alarmService;

  Future<void> loadMedications({bool force = false}) async {
    if (state.isLoading) {
      return;
    }
    if (state.hasLoaded && !force) {
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final medications = await _remoteDataSource.getMedications();
      state = state.copyWith(
        medications: medications,
        isLoading: false,
        hasLoaded: true,
      );
      await _syncNotifications(medications);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: _readableError(error),
        hasLoaded: true,
      );
    }
  }

  Future<void> saveMedication({
    MedicationModel? existingMedication,
    required String name,
    required String dosage,
    String? form,
    String? instructions,
    required DateTime startDate,
    DateTime? endDate,
    required FrequencyType frequencyType,
    required int frequencyInterval,
    required bool reminderEnabled,
    required List<String> reminderTimes,
    List<int>? reminderDays,
  }) async {
    state = state.copyWith(isSaving: true, error: null);

    try {
      final medicationPayload = <String, dynamic>{
        'name': name,
        'dosage': dosage,
        'form': _nullableText(form),
        'instructions': _nullableText(instructions),
        'start_date': _dateOnly(startDate),
        'end_date': endDate == null ? null : _dateOnly(endDate),
        'frequency_type': frequencyType.value,
        'frequency_interval': frequencyInterval,
      };

      MedicationModel medication;
      if (existingMedication == null) {
        medication = await _remoteDataSource.createMedication(medicationPayload);
      } else {
        medication = await _remoteDataSource.updateMedication(
          existingMedication.id,
          medicationPayload,
        );
      }

      if (reminderEnabled && reminderTimes.isNotEmpty) {
        final existingReminders = existingMedication?.reminders ?? [];
        
        // Delete reminders that are no longer in the list
        for (final existing in existingReminders) {
          if (!reminderTimes.contains(existing.reminderTime)) {
            await _remoteDataSource.deleteReminder(existing.id);
            await _alarmService.cancelAlarm(existing.id);
          }
        }

        // Add or Update reminders
        for (final time in reminderTimes) {
          final existing = existingReminders.cast<ReminderModel?>().firstWhere(
            (r) => r?.reminderTime == time,
            orElse: () => null,
          );

          if (existing == null) {
            await _remoteDataSource.createReminder({
              'medication_id': medication.id,
              'reminder_time': time,
              'days_of_week': reminderDays?.isEmpty == true ? null : reminderDays,
              'enabled': true,
            });
          } else {
            await _remoteDataSource.updateReminder(existing.id, {
              'reminder_time': time,
              'days_of_week': reminderDays?.isEmpty == true ? null : reminderDays,
              'enabled': true,
            });
          }
        }
      } else {
        // Disable or delete all reminders
        for (final reminder in existingMedication?.reminders ?? []) {
          await _remoteDataSource.deleteReminder(reminder.id);
          await _alarmService.cancelAlarm(reminder.id);
        }
      }

      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> deleteMedication(MedicationModel medication) async {
    state = state.copyWith(isSaving: true, error: null);
    try {
      await _remoteDataSource.deleteMedication(medication.id);
      for (final reminder in medication.reminders) {
        await _alarmService.cancelAlarm(reminder.id);
      }
      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> deleteReminder(ReminderModel reminder) async {
    state = state.copyWith(isSaving: true, error: null);
    try {
      await _remoteDataSource.deleteReminder(reminder.id);
      await _alarmService.cancelAlarm(reminder.id);
      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> toggleReminder(ReminderModel reminder, bool enabled) async {
    state = state.copyWith(isSaving: true, error: null);
    try {
      final updatedReminder = await _remoteDataSource.updateReminder(reminder.id, {
        'enabled': enabled,
      });
      if (updatedReminder.enabled) {
        final medication = _findMedication(updatedReminder.medicationId);
        if (medication != null) {
          await _scheduleReminder(medication, updatedReminder);
        }
      } else {
        await _alarmService.cancelAlarm(reminder.id);
      }
      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> markReminderTaken(ReminderModel reminder) async {
    state = state.copyWith(isSaving: true, error: null);
    try {
      await _remoteDataSource.markReminderTaken(
        reminder.id,
        scheduledTime: reminder.nextTriggerAt,
      );
      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> skipReminder(ReminderModel reminder) async {
    state = state.copyWith(isSaving: true, error: null);
    try {
      await _remoteDataSource.skipReminder(
        reminder.id,
        scheduledTime: reminder.nextTriggerAt,
      );
      await loadMedications(force: true);
      state = state.copyWith(isSaving: false);
    } catch (error) {
      state = state.copyWith(isSaving: false, error: _readableError(error));
      rethrow;
    }
  }

  Future<void> _syncNotifications(List<MedicationModel> medications) async {
    for (final medication in medications) {
      for (final reminder in medication.reminders) {
        if (reminder.enabled) {
          await _scheduleReminder(medication, reminder);
        } else {
          await _alarmService.cancelAlarm(reminder.id);
        }
      }
    }
  }

  Future<void> _scheduleReminder(
    MedicationModel medication,
    ReminderModel reminder,
  ) async {
    final backendScheduledTime = reminder.nextTriggerAt;
    final scheduledTime = backendScheduledTime != null &&
            backendScheduledTime.isAfter(DateTime.now())
        ? backendScheduledTime
        : _nextDateForReminder(reminder);
    // Debug log: scheduled alarms must use a real DateTime for AlarmManager,
    // not Timer/Future.delayed. Past reminder times are moved to the next day.
    debugPrint(
      '[MedicationNotifier] Scheduling reminder=${reminder.id} '
      'medication=${medication.id} time=$scheduledTime days=${reminder.daysOfWeek}',
    );
    await _alarmService.setAlarm(
      id: reminder.id,
      title: '${medication.name} zamani',
      body: '${medication.dosage} dozunu almayi unutmayin.',
      scheduledTime: scheduledTime,
      daysOfWeek: reminder.daysOfWeek,
      payload: medication.id.toString(),
    );
  }

  DateTime _nextDateForReminder(ReminderModel reminder) {
    final now = DateTime.now();
    final parts = reminder.reminderTime.split(':');
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (reminder.daysOfWeek != null && reminder.daysOfWeek!.isNotEmpty) {
      while (!reminder.daysOfWeek!.contains(candidate.weekday - 1) ||
          !candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  MedicationModel? _findMedication(int medicationId) {
    for (final medication in state.medications) {
      if (medication.id == medicationId) {
        return medication;
      }
    }
    return null;
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String? _nullableText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return value.trim();
  }

  String _readableError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
