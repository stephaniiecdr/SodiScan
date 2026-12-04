import '../../core/errors/failures.dart';
import '../entities/food_consumption.dart';
import '../repositories/consumption_repository.dart';
import '../validation/consumption_rules.dart';

const String consumedAtInFutureMessage = 'Jam konsumsi tidak boleh melewati waktu sekarang.';

class RecordConsumption {
  RecordConsumption(this._repository, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final ConsumptionRepository _repository;
  final DateTime Function() _clock;

  /// [consumedAt] untuk makanan yang dicatat belakangan (mis. sarapan tadi pagi).
  /// Jika `null`, waktu konsumsi = sekarang.
  Future<FoodConsumption> call({
    required String productName,
    required double sodiumMg,
    ConsumptionSource source = ConsumptionSource.manual,
    String? barcode,
    DateTime? consumedAt,
  }) async {
    final name = validateConsumptionInput(productName: productName, sodiumMg: sodiumMg);

    final now = _clock();
    if (consumedAt != null && consumedAt.isAfter(now)) throw const ValidationFailure(consumedAtInFutureMessage);
    final consumption = FoodConsumption(
      id: now.microsecondsSinceEpoch.toString(),
      barcode: barcode,
      productName: name,
      sodiumMg: sodiumMg,
      source: source,
      consumedAt: consumedAt ?? now,
    );
    await _repository.saveConsumption(consumption);
    return consumption;
  }
}
