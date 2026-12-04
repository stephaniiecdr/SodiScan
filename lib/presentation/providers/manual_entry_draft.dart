import '../../domain/entities/food_consumption.dart';

/// Data awal untuk form Input Manual saat pencarian produk tidak berhasil,
/// supaya pengguna tidak perlu mengetik ulang nama produk dan barcode tetap tercatat.
class ManualEntryDraft {
  const ManualEntryDraft({this.productName, this.barcode});

  final String? productName;
  final String? barcode;
}

/// Hasil halaman Cari Produk: konsumsi sudah disimpan, atau pengguna memilih Input Manual.
class LookupResult {
  /// [saveToQuick] berisi catatan yang juga ingin disimpan ke Catat Cepat.
  const LookupResult.saved({this.saveToQuick}) : manualEntry = null;
  const LookupResult.manualEntry(ManualEntryDraft this.manualEntry) : saveToQuick = null;

  final ManualEntryDraft? manualEntry;
  final FoodConsumption? saveToQuick;

  bool get isSaved => manualEntry == null;
}
