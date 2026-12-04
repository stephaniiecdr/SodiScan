import 'food_consumption.dart';

/// Makanan yang disimpan pengguna ke daftar "Catat Cepat" agar bisa dicatat ulang dengan sekali ketuk.
class QuickFood {
  const QuickFood({
    required this.productName,
    required this.sodiumMg,
    required this.source,
    required this.addedAt,
    this.barcode,
  });

  final String productName;
  final double sodiumMg;
  final ConsumptionSource source;
  final String? barcode;
  final DateTime addedAt;

  String get key => foodNameKey(productName);
}

/// Kunci pembanding nama makanan: huruf besar/kecil dan spasi berlebih dianggap sama.
String foodNameKey(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
