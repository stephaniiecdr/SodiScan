import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/daily_nutrition.dart';
import '../../../domain/entities/risk_status.dart';
import '../../../domain/usecases/get_consumption_history.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../providers/add_consumption_state.dart';
import '../../providers/history_notifier.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/consumption_tile.dart';
import '../../widgets/risk_status_badge.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  static Route<void> route(BuildContext context) {
    final getConsumptionHistory = context.read<GetConsumptionHistory>();

    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/history'),
      builder: (_) => ChangeNotifierProvider(
        create: (_) => HistoryNotifier(getConsumptionHistory: getConsumptionHistory)..load(),
        child: const HistoryScreen(),
      ),
    );
  }

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final Map<DateTime, GlobalKey> _dayKeys = {};
  final ScrollController _scroll = ScrollController();
  DateTime? _selected;

  /// Minggu yang ditampilkan grafik: 0 = minggu ini, -1 = minggu lalu, dan seterusnya.
  int _weekOffset = 0;

  void _changeWeek(int delta) => setState(() {
    _weekOffset += delta;
    _selected = null;
  });

  GlobalKey _keyFor(DateTime date) => _dayKeys.putIfAbsent(date, GlobalKey.new);

  /// Hari ini (tanpa jam). Memakai jam dari notifier Beranda jika ada, agar bisa dipalsukan di test.
  DateTime _today(BuildContext context) {
    final now = context.read<AddConsumptionNotifier?>()?.now() ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Memilih hari di grafik lalu menggulir ke kartunya. ListView hanya membangun kartu yang
  /// dekat layar, jadi kartu yang jauh di bawah dicari dengan menggulir per layar sampai terbangun.
  Future<void> _select(DateTime date) async {
    setState(() => _selected = date);
    for (var attempt = 0; attempt < 50 && mounted; attempt++) {
      final cardContext = _dayKeys[date]?.currentContext;
      if (cardContext != null && cardContext.mounted) {
        await Scrollable.ensureVisible(
          cardContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
        return;
      }
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.pixels >= position.maxScrollExtent) return;
      _scroll.jumpTo((position.pixels + position.viewportDimension).clamp(0, position.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HistoryNotifier>().state;
    final days = state.days;

    return Scaffold(
      appBar: AppBar(leadingWidth: 64, leading: const AppBackButton()),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _LargeHeader(),
          Expanded(
            child: switch (state.status) {
              LoadStatus.loading => const Center(child: CircularProgressIndicator()),
              LoadStatus.error => Center(
                child: SingleChildScrollView(
                  child: StateMessage(
                    icon: Icons.error_outline_rounded,
                    tone: StateTone.danger,
                    title: 'Terjadi Kesalahan',
                    message: state.errorMessage ?? HistoryNotifier.loadErrorText,
                    actionLabel: 'Coba Lagi',
                    onAction: context.read<HistoryNotifier>().load,
                  ),
                ),
              ),
              LoadStatus.empty => const Center(
                child: SingleChildScrollView(
                  child: StateMessage(
                    icon: Icons.event_busy_outlined,
                    title: 'Belum Ada Riwayat',
                    message: 'Konsumsi yang Anda catat akan muncul di sini.',
                  ),
                ),
              ),
              LoadStatus.success => _buildDays(context, days),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDays(BuildContext context, List<DailyNutrition> days) {
    final today = _today(context);
    final thisWeek = startOfWeek(today);
    final weekStart = DateTime(thisWeek.year, thisWeek.month, thisWeek.day + 7 * _weekOffset);
    final weekEnd = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
    final lastPassed = weekEnd.isAfter(today) ? today : weekEnd;
    // Bawaannya hari terbaru yang ada catatannya di minggu ini; jika tidak ada, hari terakhir yang sudah lewat.
    final latestWithData = days
        .map((day) => day.date)
        .where((date) => !date.isBefore(weekStart) && !date.isAfter(lastPassed))
        .firstOrNull;
    final selected = _selected ?? latestWithData ?? lastPassed;
    final chart = _WeekChart(
      days: days,
      weekStart: weekStart,
      today: today,
      selected: selected,
      onSelect: _select,
      // Panah hanya aktif jika ada minggu lain yang bisa dilihat.
      onPrevious: days.last.date.isBefore(weekStart) ? () => _changeWeek(-1) : null,
      onNext: _weekOffset < 0 ? () => _changeWeek(1) : null,
    );
    Widget card(DailyNutrition day) => _DayCard(key: _keyFor(day.date), day: day);

    if (isExpandedWidth(context)) {
      final rowCount = (days.length / 2).ceil();
      // Dua kartu per baris di layar lebar. Disusun per baris (bukan per kolom) agar
      // urutan baca pembaca layar tetap dari tanggal terbaru.
      return ListView.separated(
        key: const Key('historyGrid'),
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        itemCount: rowCount + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, index) {
          if (index == 0) return chart;
          final row = index - 1;
          final left = days[row * 2];
          final right = row * 2 + 1 < days.length ? days[row * 2 + 1] : null;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: card(left)),
              const SizedBox(width: 14),
              Expanded(child: right == null ? const SizedBox.shrink() : card(right)),
            ],
          );
        },
      );
    }

    return ListView.separated(
      controller: _scroll,
      padding: adaptivePadding(context, base: 20).copyWith(top: 4, bottom: 32),
      itemCount: days.length + 1,
      separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 24 : 14),
      itemBuilder: (_, index) => index == 0 ? chart : card(days[index - 1]),
    );
  }
}

class _LargeHeader extends StatelessWidget {
  const _LargeHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Semantics(
        header: true,
        child: Text('Riwayat Konsumsi', style: textTheme.headlineSmall?.copyWith(fontSize: 26, height: 1.25)),
      ),
    );
  }
}

/// Awal minggu kalender (hari Minggu) untuk [date].
DateTime startOfWeek(DateTime date) => DateTime(date.year, date.month, date.day - date.weekday % 7);

/// Ringkasan satu minggu kalender (Minggu–Sabtu): rata-rata hari yang tercatat, jumlah hari dalam batas,
/// dan grafik batang. Hari tanpa catatan tampil sebagai batang kosong, hari yang belum lewat tampil samar.
class _WeekChart extends StatelessWidget {
  const _WeekChart({
    required this.days,
    required this.weekStart,
    required this.today,
    required this.selected,
    required this.onSelect,
    required this.onPrevious,
    required this.onNext,
  });

  final List<DailyNutrition> days;
  final DateTime weekStart;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final limit = days.first.dailyLimitMg;
    final byDate = {for (final day in days) day.date: day};
    final window = [for (var i = 0; i < 7; i++) DateTime(weekStart.year, weekStart.month, weekStart.day + i)];
    final totals = [for (final date in window) byDate[date]?.totalSodiumMg ?? 0];
    final logged = totals.where((t) => t > 0).toList();
    final average = logged.isEmpty ? 0.0 : logged.reduce((a, b) => a + b) / logged.length;
    final within = logged.where((t) => t <= limit).length;
    // "Dalam batas X dari N hari": di minggu berjalan N = hari yang sudah lewat, termasuk hari ini.
    final passedDays = window.where((date) => !date.isAfter(today)).length;
    final maxValue = math.max(limit * 1.2, totals.reduce(math.max));
    final arrowStyle = IconButton.styleFrom(foregroundColor: AppColors.navy900);

    Widget stat(String label, String value, String unit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                ),
                TextSpan(
                  text: ' $unit',
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            style: const TextStyle(color: AppColors.navy900),
          ),
        ],
      );
    }

    return Card(
      key: const Key('historyWeekChart'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('historyPreviousWeek'),
                  tooltip: 'Minggu sebelumnya',
                  style: arrowStyle,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: onPrevious,
                ),
                Expanded(
                  child: Text(
                    formatDateRange(window.first, window.last),
                    key: const Key('historyWeekRange'),
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('historyNextWeek'),
                  tooltip: 'Minggu berikutnya',
                  style: arrowStyle,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: onNext,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 28,
              runSpacing: 12,
              children: [
                stat('Rata-rata harian', formatSodiumMg(average).replaceAll(' mg', ''), 'mg'),
                stat('Dalam batas', '$within', 'dari $passedDays hari'),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 124,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const labelArea = 30.0;
                  const topGap = 16.0;
                  final barArea = constraints.maxHeight - labelArea - topGap;
                  final targetBottom = labelArea + barArea * (limit / maxValue);

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: targetBottom,
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Target ${formatSodiumMg(limit).replaceAll(' mg', '')}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.navy500,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              CustomPaint(size: const Size(double.infinity, 1), painter: _DashedLinePainter()),
                            ],
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < window.length; i++)
                              Expanded(
                                child: _Bar(
                                  date: window[i],
                                  total: totals[i],
                                  status: byDate[window[i]]?.riskStatus,
                                  heightFactor: totals[i] / maxValue,
                                  barArea: barArea,
                                  selected: window[i] == selected,
                                  isFuture: window[i].isAfter(today),
                                  onTap: byDate.containsKey(window[i]) ? () => onSelect(window[i]) : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.date,
    required this.total,
    required this.status,
    required this.heightFactor,
    required this.barArea,
    required this.selected,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime date;
  final double total;
  final RiskStatus? status;
  final double heightFactor;
  final double barArea;
  final bool selected;

  /// Hari di minggu berjalan yang belum lewat: batang ditampilkan samar.
  final bool isFuture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = status == null || total <= 0
        ? (isFuture ? AppColors.navy50 : AppColors.navy100)
        : riskStatusSolid(status!);
    final barHeight = math.max(4.0, barArea * heightFactor.clamp(0.0, 1.0));
    final label = total > 0
        ? '${formatDateId(date)}, ${formatSodiumMg(total)}, ${riskStatusLabel(status!)}'
        : isFuture
        ? '${formatDateId(date)}, belum berlalu'
        : '${formatDateId(date)}, tidak ada catatan';

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: selected || total <= 0 ? 1 : 0.35,
              child: Container(
                width: 26,
                height: barHeight,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? AppColors.navy900 : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: 34,
                height: 24,
                child: Center(
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      formatWeekdayShort(date),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navy500.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DayCard extends StatelessWidget {
  const _DayCard({super.key, required this.day});

  final DailyNutrition day;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('historyDay-${day.date.toIso8601String()}'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.start,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(header: true, child: Text(formatDateId(day.date), style: textTheme.titleMedium)),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Total '),
                                TextSpan(
                                  text: formatSodiumMg(day.totalSodiumMg),
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                                ),
                                TextSpan(text: ' / ${formatSodiumMg(day.dailyLimitMg)}'),
                              ],
                            ),
                            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontSize: 13),
                          ),
                        ],
                      ),
                      RiskStatusBadge(status: day.riskStatus),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                RiskProgressBar(value: day.progress, status: day.riskStatus),
              ],
            ),
          ),
          const Divider(),
          for (var i = 0; i < day.consumptions.length; i++) ...[
            if (i > 0) const Divider(),
            ConsumptionTile(consumption: day.consumptions[i]),
          ],
        ],
      ),
    );
  }
}
