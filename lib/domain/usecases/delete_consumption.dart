import '../entities/food_consumption.dart';
import '../repositories/consumption_repository.dart';

class DeleteConsumption {
  const DeleteConsumption(this._repository);

  final ConsumptionRepository _repository;

  Future<void> call(String id) => _repository.deleteConsumption(id);

  /// Mengembalikan catatan yang baru dihapus ("Urungkan"). Catatan disimpan ulang dengan id
  /// yang sama sehingga tombstone-nya ikut terhapus dan tidak dobel saat sinkronisasi.
  Future<void> undo(FoodConsumption consumption) => _repository.saveConsumption(consumption);
}
