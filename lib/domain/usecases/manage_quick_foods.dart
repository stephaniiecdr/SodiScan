import '../entities/food_consumption.dart';
import '../entities/frequent_food.dart';
import '../entities/quick_food.dart';
import '../repositories/consumption_repository.dart';
import '../repositories/quick_food_repository.dart';
import '../validation/consumption_rules.dart';

/// Fitur Catat Cepat: daftar makanan yang disimpan pengguna secara manual, ditambah saran
/// untuk makanan yang sering dicatat tetapi belum disimpan.
class ManageQuickFoods {
  ManageQuickFoods(this._quickFoods, this._consumptions, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// Makanan disarankan jika dicatat minimal [suggestionMinCount] kali dalam [suggestionWindow] terakhir.
  static const int suggestionMinCount = 3;
  static const Duration suggestionWindow = Duration(days: 14);

  final QuickFoodRepository _quickFoods;
  final ConsumptionRepository _consumptions;
  final DateTime Function() _clock;

  /// Daftar Catat Cepat, diurutkan dari yang paling sering dicatat lalu yang terbaru.
  /// `count` dan `lastConsumedAt` dihitung dari riwayat konsumsi.
  Future<List<FrequentFood>> list() async {
    final pinned = await _quickFoods.getAll();
    if (pinned.isEmpty) return const [];
    final history = _groupByName(await _consumptions.getAllConsumptions());

    final foods = [
      for (final food in pinned)
        FrequentFood(
          productName: food.productName,
          sodiumMg: food.sodiumMg,
          source: food.source,
          barcode: food.barcode,
          count: history[food.key]?.length ?? 0,
          lastConsumedAt: _latest(history[food.key])?.consumedAt ?? food.addedAt,
        ),
    ]..sort(_byCountThenRecent);
    return foods;
  }

  /// Makanan yang sering dicatat dalam 14 hari terakhir tetapi belum disimpan dan sarannya belum ditolak.
  Future<List<FrequentFood>> suggestions() async {
    final since = _clock().subtract(suggestionWindow);
    final pinnedKeys = (await _quickFoods.getAll()).map((food) => food.key).toSet();
    final dismissed = await _quickFoods.getDismissedKeys();
    final recent = (await _consumptions.getAllConsumptions()).where((item) => item.consumedAt.isAfter(since));

    final foods = <FrequentFood>[];
    _groupByName(recent).forEach((key, items) {
      if (items.length < suggestionMinCount || pinnedKeys.contains(key) || dismissed.contains(key)) return;
      final latest = _latest(items)!;
      foods.add(
        FrequentFood(
          productName: latest.productName,
          sodiumMg: latest.sodiumMg,
          source: latest.source,
          barcode: latest.barcode,
          count: items.length,
          lastConsumedAt: latest.consumedAt,
        ),
      );
    });
    return foods..sort(_byCountThenRecent);
  }

  Future<void> pin({
    required String productName,
    required double sodiumMg,
    ConsumptionSource source = ConsumptionSource.manual,
    String? barcode,
  }) async {
    final name = validateConsumptionInput(productName: productName, sodiumMg: sodiumMg);
    await _quickFoods.save(
      QuickFood(productName: name, sodiumMg: sodiumMg, source: source, barcode: barcode, addedAt: _clock()),
    );
  }

  Future<void> unpin(String productName) => _quickFoods.remove(productName);

  Future<void> dismissSuggestion(String productName) => _quickFoods.dismiss(productName);

  static Map<String, List<FoodConsumption>> _groupByName(Iterable<FoodConsumption> items) {
    final groups = <String, List<FoodConsumption>>{};
    for (final item in items) {
      groups.putIfAbsent(foodNameKey(item.productName), () => []).add(item);
    }
    return groups;
  }

  static FoodConsumption? _latest(List<FoodConsumption>? items) {
    if (items == null || items.isEmpty) return null;
    return items.reduce((a, b) => a.consumedAt.isAfter(b.consumedAt) ? a : b);
  }

  static int _byCountThenRecent(FrequentFood a, FrequentFood b) {
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : b.lastConsumedAt.compareTo(a.lastConsumedAt);
  }
}
