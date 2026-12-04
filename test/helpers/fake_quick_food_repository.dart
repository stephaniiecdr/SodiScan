import 'package:sodiscan/core/errors/failures.dart';
import 'package:sodiscan/domain/entities/food_consumption.dart';
import 'package:sodiscan/domain/entities/quick_food.dart';
import 'package:sodiscan/domain/repositories/quick_food_repository.dart';

import 'fake_consumption_repository.dart';

class FakeQuickFoodRepository implements QuickFoodRepository {
  FakeQuickFoodRepository({List<QuickFood>? foods}) {
    for (final food in foods ?? const <QuickFood>[]) {
      this.foods[food.key] = food;
    }
  }

  final Map<String, QuickFood> foods = {};
  final Set<String> dismissed = {};
  bool failSave = false;

  @override
  Future<List<QuickFood>> getAll() async => foods.values.toList();

  @override
  Future<void> save(QuickFood food) async {
    if (failSave) throw const StorageFailure('save failed');
    foods[food.key] = food;
    dismissed.remove(food.key);
  }

  @override
  Future<void> remove(String productName) async => foods.remove(foodNameKey(productName));

  @override
  Future<Set<String>> getDismissedKeys() async => Set.of(dismissed);

  @override
  Future<void> dismiss(String productName) async => dismissed.add(foodNameKey(productName));
}

QuickFood quickFood(String name, {double sodiumMg = 750, String? barcode}) {
  return QuickFood(
    productName: name,
    sodiumMg: sodiumMg,
    source: barcode == null ? ConsumptionSource.manual : ConsumptionSource.scan,
    barcode: barcode,
    addedAt: fixedNow.subtract(const Duration(days: 3)),
  );
}

QuickFood indomieQuickFood() => quickFood('Indomie Mi Goreng', barcode: '089686010947');
