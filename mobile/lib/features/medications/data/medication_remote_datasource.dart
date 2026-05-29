import '../../../core/models/app_models.dart';
import '../../../core/network/api_client.dart';

class MedicationRemoteDataSource {
  MedicationRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<MedicationModel>> getMedications() async {
    final response = await _apiClient.get(
      '/medications',
      queryParameters: {'include_reminders': true},
    );

    return (response.data as List<dynamic>)
        .map((item) => MedicationModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MedicationModel> createMedication(Map<String, dynamic> payload) async {
    final response = await _apiClient.post('/medications', data: payload);
    return MedicationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<MedicationModel> updateMedication(
    int medicationId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.put(
      '/medications/$medicationId',
      data: payload,
    );
    return MedicationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteMedication(int medicationId) async {
    await _apiClient.delete('/medications/$medicationId');
  }

  Future<ReminderModel> createReminder(Map<String, dynamic> payload) async {
    final response = await _apiClient.post('/reminders', data: payload);
    return ReminderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ReminderModel> updateReminder(
    int reminderId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.put(
      '/reminders/$reminderId',
      data: payload,
    );
    return ReminderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteReminder(int reminderId) async {
    await _apiClient.delete('/reminders/$reminderId');
  }

  Future<MedicationLogModel> markReminderTaken(
    int reminderId, {
    DateTime? scheduledTime,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/reminders/$reminderId/mark-taken',
      queryParameters: {
        if (scheduledTime != null)
          'scheduled_time': scheduledTime.toIso8601String(),
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );

    return MedicationLogModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<MedicationLogModel> skipReminder(
    int reminderId, {
    DateTime? scheduledTime,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/reminders/$reminderId/skip',
      queryParameters: {
        if (scheduledTime != null)
          'scheduled_time': scheduledTime.toIso8601String(),
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );

    return MedicationLogModel.fromJson(response.data as Map<String, dynamic>);
  }
}
