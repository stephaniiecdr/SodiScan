/// Aturan penyamaran data pengguna sebelum masuk ke log (Pertemuan 12).
///
/// Barcode dan nama makanan bisa dipakai untuk menyusun pola makan pengguna,
/// jadi log hanya boleh berisi bentuk yang sudah disamarkan.
library;

const int _visibleBarcodeDigits = 4;

final RegExp _digitSegment = RegExp(r'^(\d{4,})(\.json)?$');
final RegExp _urlPattern = RegExp(r'''https?://[^\s'"<>)\],]+''');

/// `089686010947` → `********0947`. Panjang tetap terlihat (EAN-8 / EAN-13),
/// tetapi produknya tidak bisa ditebak dari log.
String maskBarcode(String code) {
  final value = code.trim();
  if (value.length <= _visibleBarcodeDigits) return '*' * value.length;
  final hidden = value.length - _visibleBarcodeDigits;
  return '${'*' * hidden}${value.substring(hidden)}';
}

/// Menyisakan scheme, host, port, dan path. Query string, user info, dan
/// fragment dibuang. Segmen path berupa angka (barcode atau ID catatan)
/// diganti `<barcode>` atau `<id>`.
String redactUrl(Uri url) {
  final segments = [
    for (final segment in url.pathSegments)
      switch (_digitSegment.firstMatch(segment)) {
        final match? when match.group(2) != null => '<barcode>${match.group(2)}',
        _? => '<id>',
        null => segment,
      },
  ];
  final port = url.hasPort ? ':${url.port}' : '';
  final path = segments.isEmpty ? '' : '/${segments.join('/')}';
  return '${url.scheme}://${url.host}$port$path';
}

/// Menyamarkan semua URL di dalam teks bebas, misalnya pesan exception
/// `ClientException ... uri=https://.../product/089686010947.json`.
String redactText(String text) => text.replaceAllMapped(_urlPattern, (match) {
  final url = Uri.tryParse(match.group(0)!);
  return url == null || url.host.isEmpty ? match.group(0)! : redactUrl(url);
});
