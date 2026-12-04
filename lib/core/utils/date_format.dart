const List<String> _dayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const List<String> _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String formatDateId(DateTime date) {
  return '${_dayNames[date.weekday - 1]}, ${date.day} ${_monthNames[date.month - 1]} ${date.year}';
}

/// Nama hari tiga huruf, misalnya "Kam".
String formatWeekdayShort(DateTime date) => _dayNames[date.weekday - 1].substring(0, 3);

/// Tanggal dan bulan singkat, misalnya "25 Sep".
String formatDayMonth(DateTime date) => '${date.day} ${_monthNames[date.month - 1]}';

/// Rentang tanggal singkat, misalnya "25 Sep – 1 Okt 2026".
String formatDateRange(DateTime start, DateTime end) => '${formatDayMonth(start)} – ${formatDayMonth(end)} ${end.year}';

String formatTimeId(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}.${two(time.minute)}.${two(time.second)}';
}
