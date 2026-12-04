import '../entities/quick_food.dart';

abstract class QuickFoodRepository {
  Future<List<QuickFood>> getAll();

  /// Menyimpan atau mengganti makanan dengan nama yang sama (lihat [foodNameKey]).
  Future<void> save(QuickFood food);

  Future<void> remove(String productName);

  /// Kunci nama makanan yang sarannya sudah ditolak ("Nanti saja").
  Future<Set<String>> getDismissedKeys();

  Future<void> dismiss(String productName);
}
