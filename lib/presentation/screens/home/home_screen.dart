import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/daily_nutrition.dart';
import '../../../domain/entities/food_consumption.dart';
import '../../../domain/entities/frequent_food.dart';
import '../../../domain/entities/risk_status.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../providers/add_consumption_state.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/consumption_tile.dart';
import '../../widgets/risk_status_badge.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';
import '../add_consumption/add_consumption_screen.dart';
import '../history/history_screen.dart';
import '../product_lookup/product_lookup_screen.dart';
import '../quick_foods/quick_foods_screen.dart';
import '../scanner/scanner_screen.dart';
import '../server_sync/server_sync_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AddConsumptionNotifier>().state;

    return Scaffold(
      // Konten bergulir di belakang bottom nav yang mengambang.
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HomeHeader(date: state.summary?.date ?? DateTime.now()),
            Expanded(
              child: switch (state.loadStatus) {
                LoadStatus.loading => const _LoadingView(),
                LoadStatus.error => Center(
                  child: SingleChildScrollView(
                    child: StateMessage(
                      icon: Icons.error_outline_rounded,
                      tone: StateTone.danger,
                      title: 'Terjadi Kesalahan',
                      message: state.loadErrorMessage ?? AddConsumptionNotifier.loadErrorText,
                      actionLabel: 'Coba Lagi',
                      onAction: context.read<AddConsumptionNotifier>().retry,
                    ),
                  ),
                ),
                LoadStatus.empty || LoadStatus.success => RefreshIndicator(
                  onRefresh: context.read<AddConsumptionNotifier>().refresh,
                  child: _HomeContent(state: state),
                ),
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: const _HomeNavBar(),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final actionStyle = IconButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.navy900,
      fixedSize: const Size(42, 42),
      side: const BorderSide(color: AppColors.line),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
      child: Row(
        children: [
          const AppLogo(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'SodiScan',
                    style: textTheme.titleLarge?.copyWith(fontSize: 17, height: 1.1, letterSpacing: -0.3),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatDateId(date),
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500, height: 1.2),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('openServerSyncButton'),
            tooltip: 'Sinkronisasi Server',
            style: actionStyle,
            icon: const Icon(Icons.cloud_sync_outlined, size: 20),
            onPressed: () => Navigator.of(context).push(ServerSyncScreen.route(context)),
          ),
          IconButton(
            key: const Key('openSettingsButton'),
            tooltip: 'Pengaturan',
            style: actionStyle,
            icon: const Icon(Icons.settings_outlined, size: 20),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.state});

  final AddConsumptionState state;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary!;
    final isEmpty = state.loadStatus == LoadStatus.empty;
    // Ruang bawah agar item terakhir bisa digulir ke atas bottom nav yang mengambang.
    final bottomInset = 24 + MediaQuery.paddingOf(context).bottom;
    final top = [
      _DailySummaryCard(summary: summary, isEmpty: isEmpty),
      const SizedBox(height: 16),
      const _ActionButtons(),
      if (!isEmpty && summary.riskStatus != RiskStatus.safe) ...[
        const SizedBox(height: 12),
        _RiskTip(status: summary.riskStatus),
      ],
      if (state.quickFoodsEnabled) ...[
        const SizedBox(height: 28),
        _QuickAddSection(
          foods: state.frequentFoods,
          suggestion: state.quickSuggestions.firstOrNull,
          isSubmitting: state.isSubmitting,
        ),
      ],
    ];
    final consumptions = summary.consumptions;
    final today = [
      SectionHeader(
        title: 'Konsumsi Hari Ini',
        subtitle: isEmpty ? null : '${consumptions.length} catatan · ${formatSodiumMg(summary.totalSodiumMg)}',
      ),
      if (isEmpty)
        const _EmptyToday()
      else
        GroupedCard(
          children: [
            for (final consumption in consumptions)
              ConsumptionTile(
                consumption: consumption,
                onEdit: () => Navigator.of(context).push(AddConsumptionScreen.route(consumption: consumption)),
                onDelete: () => _deleteWithUndo(context, consumption),
              ),
          ],
        ),
    ];

    if (isExpandedWidth(context)) {
      return TwoPaneLayout(
        key: const Key('homeTwoPane'),
        primary: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset),
          children: top,
        ),
        secondary: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset),
          children: today,
        ),
      );
    }

    return ListView(
      key: const Key('homeSinglePane'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: adaptivePadding(context, base: 20).copyWith(top: 8, bottom: bottomInset),
      children: [...top, const SizedBox(height: 28), ...today],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [CircularProgressIndicator(), SizedBox(height: 12), Text('Memuat data...')],
      ),
    );
  }
}

class _DailySummaryCard extends StatelessWidget {
  const _DailySummaryCard({required this.summary, required this.isEmpty});

  final DailyNutrition summary;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = summary.riskStatus;
    final remaining = summary.isOverLimit
        ? 'Melebihi batas ${formatSodiumMg(summary.exceededMg)}'
        : 'Sisa ${formatSodiumMg(summary.remainingMg)} dari batas harian';
    final semanticsLabel =
        'Ringkasan ${formatDateId(summary.date)}. '
        'Total natrium ${formatSodiumMg(summary.totalSodiumMg)} dari batas ${formatSodiumMg(summary.dailyLimitMg)}. '
        'Status ${riskStatusLabel(status)}. $remaining.';
    final percent = summary.dailyLimitMg <= 0
        ? 0
        : (summary.totalSodiumMg / summary.dailyLimitMg * 100).clamp(0, 999).round();
    final accent = isEmpty ? Colors.white.withValues(alpha: 0.85) : riskStatusAccent(status);
    final total = formatSodiumMg(summary.totalSodiumMg).replaceAll(' mg', '');

    return Semantics(
      key: const Key('dailySummarySemantics'),
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: const [
            BoxShadow(color: Color(0xB30D1F3F), blurRadius: 36, offset: Offset(0, 18), spreadRadius: -18),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    'Total natrium hari ini',
                    style: textTheme.titleMedium?.copyWith(color: Colors.white, fontSize: 17, letterSpacing: -0.2),
                  ),
                  RiskStatusBadge(status: status, onDark: true, small: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text.rich(
              key: const Key('dailyTotalText'),
              TextSpan(
                children: [
                  TextSpan(
                    text: total,
                    style: const TextStyle(fontSize: 46, height: 1, fontWeight: FontWeight.w800, letterSpacing: -1.4),
                  ),
                  TextSpan(
                    text: ' mg / ${formatSodiumMg(summary.dailyLimitMg)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                key: const Key('dailyProgress'),
                value: summary.progress,
                minHeight: 10,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                color: riskStatusSolid(status),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(isEmpty ? Icons.info_outline_rounded : riskStatusIcon(status), size: 17, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    remaining,
                    key: const Key('remainingText'),
                    style: textTheme.bodyMedium?.copyWith(color: accent, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$percent%',
                  style: textTheme.bodyMedium?.copyWith(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Saran singkat saat status Mendekati Batas atau Bahaya.
class _RiskTip extends StatelessWidget {
  const _RiskTip({required this.status});

  final RiskStatus status;

  @override
  Widget build(BuildContext context) {
    final color = riskStatusColor(status);
    final isDanger = status == RiskStatus.danger;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: riskStatusTint(status), borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isDanger ? Icons.warning_amber_rounded : Icons.lightbulb_outline_rounded, size: 19, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isDanger
                  ? 'Asupan hari ini sudah melewati batas. Pilih makanan segar tanpa tambahan garam dan perbanyak air putih.'
                  : 'Anda mendekati batas harian. Periksa label natrium sebelum makan berikutnya.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: color, fontSize: 13, fontWeight: FontWeight.w500, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons();

  @override
  Widget build(BuildContext context) {
    Widget content(IconData icon, String label, {required Color tile, required Color iconColor}) {
      return Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: tile, borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Flexible(child: Text(label)),
        ],
      );
    }

    const padding = EdgeInsets.fromLTRB(10, 10, 12, 10);
    final textStyle = Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14);
    final scan = FilledButton(
      key: const Key('scanBarcodeButton'),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        padding: padding,
        alignment: Alignment.centerLeft,
        backgroundColor: AppColors.navy800,
        foregroundColor: Colors.white,
        textStyle: textStyle,
      ),
      onPressed: () => _openProductLookup(context),
      child: content(
        Icons.qr_code_scanner_rounded,
        'Pindai Barcode',
        tile: Colors.white.withValues(alpha: 0.12),
        iconColor: Colors.white,
      ),
    );
    final manual = OutlinedButton(
      key: const Key('manualInputButton'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        padding: padding,
        alignment: Alignment.centerLeft,
        textStyle: textStyle,
      ),
      onPressed: () => _openManualInput(context),
      child: content(Icons.edit_note_rounded, 'Input Manual', tile: AppColors.navy50, iconColor: AppColors.navy800),
    );

    if (isLargeText(context)) {
      return Column(
        key: const Key('actionButtonsStacked'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [scan, const SizedBox(height: 12), manual],
      );
    }

    return Row(
      children: [
        Expanded(child: scan),
        const SizedBox(width: 12),
        Expanded(child: manual),
      ],
    );
  }
}

class _QuickAddSection extends StatelessWidget {
  const _QuickAddSection({required this.foods, required this.suggestion, required this.isSubmitting});

  final List<FrequentFood> foods;
  final FrequentFood? suggestion;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context) {
    final suggestion = this.suggestion;

    return Column(
      key: const Key('quickAddSection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Catat Cepat',
          subtitle: foods.isEmpty ? null : 'Ketuk untuk mencatat lagi',
          trailing: TextButton(
            key: const Key('quickFoodsSeeAll'),
            onPressed: () => Navigator.of(context).push(QuickFoodsScreen.route()),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Text('Lihat semua'), Icon(Icons.chevron_right_rounded, size: 18)],
            ),
          ),
        ),
        if (foods.isEmpty)
          const _QuickAddHint()
        else
          // Kartu bisa digeser ke samping.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < foods.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _QuickAddCard(
                    key: Key('quickAdd_$i'),
                    food: foods[i],
                    onTap: isSubmitting ? null : () => logQuickFood(context, foods[i]),
                  ),
                ],
              ],
            ),
          ),
        if (suggestion != null) ...[const SizedBox(height: 12), QuickFoodSuggestionCard(food: suggestion)],
      ],
    );
  }
}

/// Petunjuk saat daftar Catat Cepat masih kosong.
class _QuickAddHint extends StatelessWidget {
  const _QuickAddHint();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const Key('quickAddHint'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBadge(icon: Icons.bolt_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Simpan makanan favorit agar bisa dicatat dengan sekali ketuk.',
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktifkan "Simpan ke Catat Cepat" saat Input Manual atau setelah memindai barcode.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAddCard extends StatelessWidget {
  const _QuickAddCard({super.key, required this.food, required this.onTap});

  final FrequentFood food;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sodium = formatSodiumMg(food.sodiumMg);

    return Tooltip(
      message: 'Catat lagi ${food.productName}, $sodium',
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: 'Catat lagi ${food.productName}, $sodium',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 150,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FoodAvatar(name: food.productName, size: 38),
                        const Spacer(),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(color: AppColors.navy900, shape: BoxShape.circle),
                          child: const Icon(Icons.add_rounded, size: 17, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 36),
                      child: Text(
                        food.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.35),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(sodium, style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 70,
                height: 70,
                child: Stack(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(color: AppColors.navy50, shape: BoxShape.circle),
                      child: const Icon(Icons.restaurant_outlined, size: 26, color: AppColors.navy700),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Icon(Icons.add_rounded, size: 16, color: AppColors.navy900),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(header: true, child: Text('Belum Ada Data', style: textTheme.titleMedium)),
            const SizedBox(height: 4),
            Text(
              'Belum ada makanan yang tercatat hari ini.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              onPressed: () => _openProductLookup(context),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
              label: const Text('Pindai sekarang'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom nav mengambang: Beranda / Riwayat di dalam pil, tombol pindai bulat di kanan.
class _HomeNavBar extends StatelessWidget {
  const _HomeNavBar();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Pudar ke warna kanvas supaya konten yang lewat di belakang nav tidak bertabrakan.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.canvas.withValues(alpha: 0), AppColors.canvas.withValues(alpha: 0.85), AppColors.canvas],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          // Label nav dibatasi agar pil tidak melebihi lebar layar saat teks diperbesar.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.line),
                      boxShadow: floatingShadow,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: _NavItem(icon: Icons.home_rounded, label: 'Beranda', selected: true),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: _NavItem(
                            key: const Key('openHistoryButton'),
                            icon: Icons.history_rounded,
                            label: 'Riwayat',
                            onTap: () => Navigator.of(context).push(HistoryScreen.route(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0xBF0D1F3F), blurRadius: 28, offset: Offset(0, 14), spreadRadius: -10),
                    ],
                  ),
                  child: IconButton.filled(
                    key: const Key('navScanButton'),
                    tooltip: 'Pindai barcode',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.navy900,
                      foregroundColor: Colors.white,
                      fixedSize: const Size(62, 62),
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 25),
                    onPressed: () => _openProductLookup(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({super.key, required this.icon, required this.label, this.selected = false, this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.navy900 : AppColors.muted;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.navy50 : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap ?? () {},
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 21, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13, color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openProductLookup(BuildContext context) async {
  final notifier = context.read<AddConsumptionNotifier>();
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final scan = await scanBarcode(context);
  if (!context.mounted) return;
  if (scan == null) {
    messenger.showSnackBar(const SnackBar(content: Text('Pemindaian dibatalkan.')));
    return;
  }

  final result = await navigator.push(ProductLookupScreen.route(context, initialBarcode: scan.barcode));
  if (result == null) return;
  if (result.isSaved) {
    final toPin = result.saveToQuick;
    if (toPin != null) {
      await notifier.pinQuickFood(
        productName: toPin.productName,
        sodiumMg: toPin.sodiumMg,
        source: toPin.source,
        barcode: toPin.barcode,
      );
    }
    await notifier.refresh();
  } else {
    await navigator.push(AddConsumptionScreen.route(draft: result.manualEntry));
  }
}

/// Target natrium bisa diubah di Pengaturan, jadi ringkasan dihitung ulang setelah kembali.
Future<void> _openSettings(BuildContext context) async {
  final notifier = context.read<AddConsumptionNotifier>();
  await Navigator.of(context).push(SettingsScreen.route(context));
  await notifier.refresh();
}

Future<void> _openManualInput(BuildContext context) => Navigator.of(context).push(AddConsumptionScreen.route());

/// Hapus langsung, lalu beri kesempatan "Urungkan" lewat snackbar selama beberapa detik.
Future<void> _deleteWithUndo(BuildContext context, FoodConsumption consumption) async {
  final notifier = context.read<AddConsumptionNotifier>();
  final messenger = ScaffoldMessenger.of(context);

  final deleted = await notifier.delete(consumption.id);
  final error = notifier.state.deleteErrorMessage;
  if (!deleted) {
    if (error == null) return;
    messenger.showSnackBar(SnackBar(content: Text(error)));
    notifier.clearDeleteError();
    return;
  }

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(AddConsumptionNotifier.deletedText(consumption.productName)),
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(
          key: const Key('undoDeleteButton'),
          label: 'Urungkan',
          onPressed: () async {
            final restored = await notifier.undoDelete(consumption);
            if (restored) return;
            messenger.showSnackBar(const SnackBar(content: Text(AddConsumptionNotifier.undoErrorText)));
            notifier.clearDeleteError();
          },
        ),
      ),
    );
}
