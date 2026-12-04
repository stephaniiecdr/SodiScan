import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/logging/app_log.dart';
import '../../../core/logging/log_entry.dart';
import '../../../core/logging/log_store.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';

/// Menampilkan log aplikasi agar masalah saat aplikasi berjalan bisa
/// ditelusuri langsung di HP, lalu disalin untuk dikirim ke pengembang.
class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  static const String copiedText = 'Log disalin ke clipboard.';
  static const String clearedText = 'Log dihapus.';
  static const String copyWarningTitle = 'Salin log ke clipboard?';
  static const String copyWarningText =
      'Log berisi riwayat aktivitas aplikasi (barcode dan alamat sudah disamarkan). '
      'Aplikasi lain dapat membaca clipboard, jadi tempelkan hanya ke pengembang yang Anda percaya.';

  static Route<void> route(BuildContext context) {
    final store = context.read<LogStore>();
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/logs'),
      builder: (_) => Provider.value(value: store, child: const LogScreen()),
    );
  }

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  LogLevel _minLevel = LogLevel.debug;
  List<LogEntry> _entries = const [];

  LogStore get _store => context.read<LogStore>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() => setState(() => _entries = _store.readAll().reversed.toList());

  List<LogEntry> get _visible => _entries.where((entry) => entry.level.index >= _minLevel.index).toList();

  Future<void> _copy() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(LogScreen.copyWarningTitle),
        content: const Text(LogScreen.copyWarningText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Salin')),
        ],
      ),
    );
    if (confirmed != true) return;
    final text = _visible.reversed.map((entry) => entry.format(withStackTrace: true)).join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    _showMessage(LogScreen.copiedText);
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua log?'),
        content: const Text('Log yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.clear();
    AppLog.i('Log', 'Log dihapus oleh pengguna');
    _reload();
    _showMessage(LogScreen.clearedText);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;

    final padding = adaptivePadding(context, base: 20);

    return Scaffold(
      appBar: subpageAppBar(
        'Log Aplikasi',
        actions: [
          IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh_rounded), onPressed: _reload),
          IconButton(
            tooltip: 'Hapus log',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _entries.isEmpty ? null : _clear,
          ),
          const SizedBox(width: 4),
          Tooltip(
            message: 'Salin log',
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              onPressed: visible.isEmpty ? null : _copy,
              icon: const Icon(Icons.copy_rounded, size: 15),
              label: const Text('Salin'),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: padding.copyWith(top: 2, bottom: 12),
            child: Row(
              children: [
                for (final level in LogLevel.values) ...[
                  if (level != LogLevel.values.first) const SizedBox(width: 8),
                  ChoiceChip(
                    key: Key('logFilter_${level.name}'),
                    label: Text(level == LogLevel.debug ? 'Semua' : '≥ ${level.label}'),
                    selected: _minLevel == level,
                    onSelected: (_) => setState(() => _minLevel = level),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const Center(
                    child: SingleChildScrollView(
                      child: StateMessage(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum Ada Log',
                        message: 'Log aktivitas dan error aplikasi akan muncul di sini.',
                      ),
                    ),
                  )
                : ListView(
                    padding: padding.copyWith(top: 0, bottom: 32),
                    children: [
                      GroupedCard(children: [for (final entry in visible) _LogTile(entry: entry)]),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.entry});

  final LogEntry entry;

  (Color, Color) get _colors => switch (entry.level) {
    LogLevel.debug => (const Color(0xFFF1F3F7), AppColors.muted),
    LogLevel.info => (AppColors.navy50, AppColors.navy700),
    LogLevel.warning => (const Color(0xFFFFF0DD), const Color(0xFF9E4F0A)),
    LogLevel.error => (AppColors.dangerSoft, AppColors.danger),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    const mono = TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Courier New', 'Courier']);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  entry.level.label,
                  style: mono.copyWith(fontSize: 10, fontWeight: FontWeight.w600, color: foreground),
                ),
              ),
              Text(
                '${formatDateId(entry.time)} ${formatTimeId(entry.time)}',
                style: mono.copyWith(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${entry.tag}: ${entry.message}', style: mono.copyWith(fontSize: 12, height: 1.5, color: AppColors.ink)),
          if (entry.error != null) ...[
            const SizedBox(height: 4),
            Text(entry.error!, style: mono.copyWith(fontSize: 11, height: 1.5, color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}
