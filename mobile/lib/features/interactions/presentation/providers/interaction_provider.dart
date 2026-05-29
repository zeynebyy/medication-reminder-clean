import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/network/api_client.dart';

final interactionProvider =
    StateNotifierProvider<InteractionNotifier, InteractionState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return InteractionNotifier(apiClient);
});

class InteractionState {
  const InteractionState({
    this.warnings = const [],
    this.history = const [],
    this.isLoading = false,
    this.error,
    this.lastCheckedMedicationNames = const [],
  });

  final List<InteractionWarningModel> warnings;
  final List<InteractionWarningModel> history;
  final bool isLoading;
  final String? error;
  final List<String> lastCheckedMedicationNames;

  InteractionState copyWith({
    List<InteractionWarningModel>? warnings,
    List<InteractionWarningModel>? history,
    bool? isLoading,
    String? error,
    List<String>? lastCheckedMedicationNames,
  }) {
    return InteractionState(
      warnings: warnings ?? this.warnings,
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      lastCheckedMedicationNames:
          lastCheckedMedicationNames ?? this.lastCheckedMedicationNames,
    );
  }
}

class InteractionNotifier extends StateNotifier<InteractionState> {
  InteractionNotifier(this._apiClient) : super(const InteractionState());

  final ApiClient _apiClient;

  Future<void> loadHistory() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.get('/interactions/history');
      final history = (response.data as List<dynamic>)
          .map(
            (item) => InteractionWarningModel.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();
      state = state.copyWith(
        history: history,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<List<InteractionWarningModel>> checkInteractions(
    List<String> medicationNames,
  ) async {
    if (medicationNames.length < 2) {
      state = state.copyWith(
        warnings: const [],
        lastCheckedMedicationNames: medicationNames,
      );
      return const [];
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.post(
        '/interactions/check',
        data: {'medication_names': medicationNames},
      );
      final warnings = (response.data as List<dynamic>)
          .map(
            (item) => InteractionWarningModel.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();
      state = state.copyWith(
        warnings: warnings,
        history: warnings.isEmpty ? state.history : warnings,
        lastCheckedMedicationNames: medicationNames,
        isLoading: false,
      );
      await loadHistory();
      return warnings;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
      rethrow;
    }
  }
}
