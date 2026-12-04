import 'package:hive/hive.dart';

import '../../core/logging/app_log.dart';
import '../../domain/entities/food_consumption.dart';
import '../../domain/entities/quick_food.dart';
import '../../domain/repositories/quick_food_repository.dart';
import 'repository_guard.dart';

/// Daftar Catat Cepat dan saran yang ditolak, disimpan di satu box Hive:
/// `food:<kunci nama>` berisi data makanan, `dismissed:<kunci nama>` menandai saran yang ditolak.
class QuickFoodRepositoryImpl implements QuickFoodRepository {
  const QuickFoodRepositoryImpl(this._box);

  static const String boxName = 'quick_foods';
  static const String _foodPrefix = 'food:';
  static const String _dismissedPrefix = 'dismissed:';

  final Box<dynamic> _box;

  @override
  Future<List<QuickFood>> getAll() {
    return guardStorage('membaca Catat Cepat', () async {
      final foods = <QuickFood>[];
      for (final key in _box.keys.whereType<String>().where((k) => k.startsWith(_foodPrefix))) {
        try {
          foods.add(_fromMap(Map<String, dynamic>.from(_box.get(key) as Map)));
        } catch (error) {
          AppLog.w('Hive', 'Data Catat Cepat $key rusak dan dilewati', error);
        }
      }
      return foods;
    });
  }

  @override
  Future<void> save(QuickFood food) {
    return guardStorage('menyimpan Catat Cepat', () async {
      await _box.put('$_foodPrefix${food.key}', _toMap(food));
      // Makanan yang sudah disimpan tidak perlu lagi ditandai sebagai saran yang ditolak.
      await _box.delete('$_dismissedPrefix${food.key}');
    });
  }

  @override
  Future<void> remove(String productName) {
    return guardStorage('menghapus Catat Cepat', () => _box.delete('$_foodPrefix${foodNameKey(productName)}'));
  }

  @override
  Future<Set<String>> getDismissedKeys() {
    return guardStorage('membaca saran Catat Cepat', () async {
      return _box.keys
          .whereType<String>()
          .where((k) => k.startsWith(_dismissedPrefix))
          .map((k) => k.substring(_dismissedPrefix.length))
          .toSet();
    });
  }

  @override
  Future<void> dismiss(String productName) {
    return guardStorage(
      'menyimpan saran Catat Cepat',
      () => _box.put('$_dismissedPrefix${foodNameKey(productName)}', true),
    );
  }

  static Map<String, dynamic> _toMap(QuickFood food) => {
    'productName': food.productName,
    'sodiumMg': food.sodiumMg,
    'source': food.source.name,
    'barcode': food.barcode,
    'addedAt': food.addedAt.toIso8601String(),
  };

  static QuickFood _fromMap(Map<String, dynamic> map) => QuickFood(
    productName: map['productName'] as String,
    sodiumMg: (map['sodiumMg'] as num).toDouble(),
    source: ConsumptionSource.values.byName(map['source'] as String),
    barcode: map['barcode'] as String?,
    addedAt: DateTime.parse(map['addedAt'] as String),
  );
}
