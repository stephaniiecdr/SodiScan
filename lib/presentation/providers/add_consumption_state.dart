import '../../domain/entities/daily_nutrition.dart';
import '../../domain/entities/frequent_food.dart';

enum LoadStatus { loading, success, empty, error }

class AddConsumptionState {
  const AddConsumptionState({
    this.loadStatus = LoadStatus.loading,
    this.summary,
    this.loadErrorMessage,
    this.isSubmitting = false,
    this.submitErrorMessage,
    this.deletingId,
    this.deleteErrorMessage,
    this.frequentFoods = const [],
    this.quickSuggestions = const [],
    this.quickFoodsEnabled = false,
  });

  /// Daftar Catat Cepat yang disimpan pengguna.
  final List<FrequentFood> frequentFoods;

  /// Makanan yang sering dicatat tetapi belum ada di Catat Cepat.
  final List<FrequentFood> quickSuggestions;

  /// `true` jika fitur Catat Cepat tersedia (bagian Catat Cepat ditampilkan di Beranda).
  final bool quickFoodsEnabled;

  final LoadStatus loadStatus;
  final DailyNutrition? summary;
  final String? loadErrorMessage;
  final bool isSubmitting;
  final String? submitErrorMessage;
  final String? deletingId;
  final String? deleteErrorMessage;

  bool get isDeleting => deletingId != null;

  AddConsumptionState copyWith({
    LoadStatus? loadStatus,
    DailyNutrition? summary,
    String? loadErrorMessage,
    bool? isSubmitting,
    String? submitErrorMessage,
    String? deletingId,
    String? deleteErrorMessage,
    List<FrequentFood>? frequentFoods,
    List<FrequentFood>? quickSuggestions,
    bool clearLoadError = false,
    bool clearSubmitError = false,
    bool clearDeleting = false,
    bool clearDeleteError = false,
  }) {
    return AddConsumptionState(
      loadStatus: loadStatus ?? this.loadStatus,
      summary: summary ?? this.summary,
      loadErrorMessage: clearLoadError ? null : loadErrorMessage ?? this.loadErrorMessage,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitErrorMessage: clearSubmitError ? null : submitErrorMessage ?? this.submitErrorMessage,
      deletingId: clearDeleting ? null : deletingId ?? this.deletingId,
      deleteErrorMessage: clearDeleteError ? null : deleteErrorMessage ?? this.deleteErrorMessage,
      frequentFoods: frequentFoods ?? this.frequentFoods,
      quickSuggestions: quickSuggestions ?? this.quickSuggestions,
      quickFoodsEnabled: quickFoodsEnabled,
    );
  }
}
