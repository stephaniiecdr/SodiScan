import '../../core/logging/app_log.dart';
import '../../core/utils/sodium_format.dart';
import '../../domain/entities/daily_nutrition.dart';
import '../../domain/entities/food_consumption.dart';
import '../../domain/entities/frequent_food.dart';
import '../../domain/usecases/delete_consumption.dart';
import '../../domain/usecases/get_daily_summary.dart';
import '../../domain/usecases/manage_quick_foods.dart';
import '../../domain/usecases/record_consumption.dart';
import '../../domain/usecases/send_sodium_alert.dart';
import '../../domain/usecases/update_consumption.dart';
import 'add_consumption_state.dart';
import 'base_notifier.dart';

class AddConsumptionNotifier extends StateNotifier<AddConsumptionState> {
  AddConsumptionNotifier({
    required GetDailySummary getDailySummary,
    required RecordConsumption recordConsumption,
    required UpdateConsumption updateConsumption,
    required DeleteConsumption deleteConsumption,
    SendSodiumAlert? sendSodiumAlert,
    ManageQuickFoods? quickFoods,
    DateTime Function()? clock,
  }) : _quickFoods = quickFoods,
       _getDailySummary = getDailySummary,
       _recordConsumption = recordConsumption,
       _updateConsumption = updateConsumption,
       _deleteConsumption = deleteConsumption,
       _sendSodiumAlert = sendSodiumAlert,
       _clock = clock ?? DateTime.now,
       super(AddConsumptionState(quickFoodsEnabled: quickFoods != null));

  static const String _tag = 'Konsumsi';
  static const String loadErrorText = 'Data tidak dapat dimuat.';
  static const String submitErrorText = 'Konsumsi gagal disimpan. Silakan coba lagi.';
  static const String updateErrorText = 'Perubahan gagal disimpan. Silakan coba lagi.';
  static const String deleteErrorText = 'Konsumsi gagal dihapus. Silakan coba lagi.';
  static const String undoErrorText = 'Catatan gagal dikembalikan. Silakan coba lagi.';
  static const String quickFoodErrorText = 'Catat Cepat gagal diperbarui. Silakan coba lagi.';

  final GetDailySummary _getDailySummary;
  final RecordConsumption _recordConsumption;
  final UpdateConsumption _updateConsumption;
  final DeleteConsumption _deleteConsumption;
  final SendSodiumAlert? _sendSodiumAlert;
  final ManageQuickFoods? _quickFoods;
  final DateTime Function() _clock;

  /// Waktu sekarang menurut jam notifier (bisa dipalsukan di test), dipakai sebagai jam konsumsi bawaan.
  DateTime now() => _clock();

  static String quickAddSuccessText(FrequentFood food) =>
      '${food.productName} dicatat lagi (${formatSodiumMg(food.sodiumMg)}).';

  static String pinnedText(String name) => '$name disimpan ke Catat Cepat.';

  static String unpinnedText(String name) => '$name dihapus dari Catat Cepat.';

  static String deletedText(String name) => '$name dihapus.';

  /// Mencatat ulang makanan dari Catat Cepat dengan sekali tekan.
  Future<bool> quickAdd(FrequentFood food) {
    return _write(
      () => _recordConsumption(
        productName: food.productName,
        sodiumMg: food.sodiumMg,
        source: food.source,
        barcode: food.barcode,
      ),
      errorText: submitErrorText,
    );
  }

  Future<void> load() async {
    emit(state.copyWith(loadStatus: LoadStatus.loading, clearLoadError: true));
    await _fetchSummary();
  }

  Future<void> retry() => load();

  Future<void> refresh() => _fetchSummary();

  /// [consumedAt] `null` berarti dimakan sekarang. [saveToQuick] juga menyimpan makanan ke Catat Cepat.
  Future<bool> submit({
    required String productName,
    required double sodiumMg,
    String? barcode,
    DateTime? consumedAt,
    bool saveToQuick = false,
  }) {
    return _write(() async {
      final saved = await _recordConsumption(
        productName: productName,
        sodiumMg: sodiumMg,
        barcode: barcode,
        consumedAt: consumedAt,
      );
      if (saveToQuick) await _pinSafely(saved);
    }, errorText: submitErrorText);
  }

  Future<bool> update(FoodConsumption original, {required String productName, required double sodiumMg}) {
    return _write(
      () => _updateConsumption(original, productName: productName, sodiumMg: sodiumMg),
      errorText: updateErrorText,
    );
  }

  void clearSubmitError() => emit(state.copyWith(clearSubmitError: true));

  void clearDeleteError() => emit(state.copyWith(clearDeleteError: true));

  Future<bool> delete(String id) async {
    if (state.isDeleting) return false;
    emit(state.copyWith(deletingId: id, clearDeleteError: true));
    try {
      await _deleteConsumption(id);
      AppLog.i(_tag, 'Hapus konsumsi $id berhasil');
    } on Exception catch (error) {
      AppLog.w(_tag, 'Hapus konsumsi $id gagal', error);
      emit(state.copyWith(clearDeleting: true, deleteErrorMessage: deleteErrorText));
      return false;
    }
    emit(state.copyWith(clearDeleting: true));
    await _fetchSummary();
    return true;
  }

  /// "Urungkan" setelah menghapus: catatan yang sama dikembalikan.
  Future<bool> undoDelete(FoodConsumption consumption) async {
    try {
      await _deleteConsumption.undo(consumption);
      AppLog.i(_tag, 'Hapus konsumsi ${consumption.id} diurungkan');
    } on Exception catch (error) {
      AppLog.w(_tag, 'Urungkan hapus ${consumption.id} gagal', error);
      emit(state.copyWith(deleteErrorMessage: undoErrorText));
      return false;
    }
    await _fetchSummary();
    return true;
  }

  /// Menyimpan makanan ke Catat Cepat (dari saran, hasil pindai, atau Urungkan lepas simpan).
  Future<bool> pinQuickFood({
    required String productName,
    required double sodiumMg,
    ConsumptionSource source = ConsumptionSource.manual,
    String? barcode,
  }) {
    return _updateQuickFoods(
      (quickFoods) => quickFoods.pin(productName: productName, sodiumMg: sodiumMg, source: source, barcode: barcode),
    );
  }

  Future<bool> unpinQuickFood(String productName) => _updateQuickFoods((quickFoods) => quickFoods.unpin(productName));

  /// "Nanti saja": saran untuk makanan ini tidak ditampilkan lagi.
  Future<bool> dismissSuggestion(String productName) =>
      _updateQuickFoods((quickFoods) => quickFoods.dismissSuggestion(productName));

  Future<bool> _updateQuickFoods(Future<void> Function(ManageQuickFoods quickFoods) action) async {
    final quickFoods = _quickFoods;
    if (quickFoods == null) return false;
    try {
      await action(quickFoods);
    } on Exception catch (error) {
      AppLog.w(_tag, 'Catat Cepat gagal diperbarui', error);
      return false;
    }
    await _refreshQuickFoods();
    return true;
  }

  /// Konsumsi sudah tersimpan; gagal menyimpan ke Catat Cepat cukup dicatat di log.
  Future<void> _pinSafely(FoodConsumption saved) async {
    try {
      await _quickFoods?.pin(
        productName: saved.productName,
        sodiumMg: saved.sodiumMg,
        source: saved.source,
        barcode: saved.barcode,
      );
    } on Exception catch (error) {
      AppLog.w(_tag, 'Simpan ke Catat Cepat gagal', error);
    }
  }

  Future<bool> _write(Future<void> Function() action, {required String errorText}) async {
    if (state.isSubmitting) return false;
    emit(state.copyWith(isSubmitting: true, clearSubmitError: true));

    final error = await runSubmit(action, fallbackMessage: errorText, tag: _tag);
    emit(state.copyWith(isSubmitting: false, submitErrorMessage: error));
    if (error != null) return false;

    await _fetchSummary();
    return true;
  }

  Future<void> _fetchSummary() async {
    final previous = state.summary;
    try {
      final summary = await _getDailySummary(_clock());
      emit(state.copyWith(loadStatus: _statusFor(summary), summary: summary, clearLoadError: true));
      await _refreshQuickFoods();
      await _alertIfNeeded(previous, summary);
    } on Exception catch (error) {
      AppLog.w(_tag, 'Ringkasan harian gagal dimuat', error);
      emit(state.copyWith(loadStatus: LoadStatus.error, loadErrorMessage: loadErrorText));
    }
  }

  /// Catat Cepat bersifat tambahan; jika gagal dimuat, ringkasan tetap tampil.
  Future<void> _refreshQuickFoods() async {
    final quickFoods = _quickFoods;
    if (quickFoods == null) return;
    try {
      emit(state.copyWith(frequentFoods: await quickFoods.list(), quickSuggestions: await quickFoods.suggestions()));
    } on Exception catch (error) {
      AppLog.w(_tag, 'Daftar catat cepat gagal dimuat', error);
      emit(state.copyWith(frequentFoods: const [], quickSuggestions: const []));
    }
  }

  Future<void> _alertIfNeeded(DailyNutrition? previous, DailyNutrition current) async {
    try {
      final sent = await _sendSodiumAlert?.call(previous: previous, current: current) ?? false;
      if (sent) AppLog.i(_tag, 'Notifikasi natrium dikirim (${current.riskStatus.name})');
    } catch (error, stack) {
      AppLog.w(_tag, 'Notifikasi natrium gagal dikirim', error, stack);
      // Notifikasi bersifat tambahan; kegagalannya tidak boleh mengganggu pencatatan.
    }
  }

  LoadStatus _statusFor(DailyNutrition summary) {
    return summary.consumptions.isEmpty ? LoadStatus.empty : LoadStatus.success;
  }
}
