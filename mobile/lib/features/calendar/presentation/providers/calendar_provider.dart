import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/network/api_client.dart';

final calendarProvider =
    StateNotifierProvider<CalendarNotifier, CalendarState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CalendarNotifier(apiClient);
});

class CalendarState {
  const CalendarState({
    required this.selectedDate,
    this.logs = const [],
    this.summary,
    this.isLoading = false,
    this.error,
  });

  final DateTime selectedDate;
  final List<MedicationLogModel> logs;
  final DailySummaryModel? summary;
  final bool isLoading;
  final String? error;

  CalendarState copyWith({
    DateTime? selectedDate,
    List<MedicationLogModel>? logs,
    DailySummaryModel? summary,
    bool? isLoading,
    String? error,
  }) {
    return CalendarState(
      selectedDate: selectedDate ?? this.selectedDate,
      logs: logs ?? this.logs,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class CalendarNotifier extends StateNotifier<CalendarState> {
  CalendarNotifier(this._apiClient)
      : super(CalendarState(selectedDate: DateTime.now()));

  final ApiClient _apiClient;

  Future<void> loadForDate(DateTime date) async {
    state = state.copyWith(selectedDate: date, isLoading: true, error: null);

    try {
      final dateOnly = _dateOnly(date);
      final logsResponse = await _apiClient.get(
        '/calendar/logs',
        queryParameters: {
          'start_date': dateOnly,
          'end_date': dateOnly,
          'limit': 100,
        },
      );
      final summaryResponse = await _apiClient.get('/calendar/summary/$dateOnly');

      final logs = logsResponse.data is List
          ? (logsResponse.data as List<dynamic>)
              .map(
                (item) => MedicationLogModel.fromJson(item as Map<String, dynamic>),
              )
              .toList()
          : <MedicationLogModel>[];

      final summary = summaryResponse.data != null && summaryResponse.data is Map
          ? DailySummaryModel.fromJson(summaryResponse.data as Map<String, dynamic>)
          : null;

      state = state.copyWith(
        logs: logs,
        summary: summary,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
