import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/frequent_food.dart';
import '../../../domain/entities/quick_food.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';

/// Mencatat ulang makanan dari Catat Cepat lalu menampilkan hasilnya di snackbar.
Future<void> logQuickFood(BuildContext context, FrequentFood food) async {
  final notifier = context.read<AddConsumptionNotifier>();
  final messenger = ScaffoldMessenger.of(context);
  final saved = await notifier.quickAdd(food);
  final message = saved ? AddConsumptionNotifier.quickAddSuccessText(food) : notifier.state.submitErrorMessage;
  if (message == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  if (!saved) notifier.clearSubmitError();
}

Future<void> _pinSuggestion(BuildContext context, FrequentFood food) async {
  final notifier = context.read<AddConsumptionNotifier>();
  final messenger = ScaffoldMessenger.of(context);
  final pinned = await notifier.pinQuickFood(
    productName: food.productName,
    sodiumMg: food.sodiumMg,
    source: food.source,
    barcode: food.barcode,
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          pinned ? AddConsumptionNotifier.pinnedText(food.productName) : AddConsumptionNotifier.quickFoodErrorText,
        ),
      ),
    );
}

/// Saran menyimpan makanan yang sering dicatat ke Catat Cepat.
class QuickFoodSuggestionCard extends StatelessWidget {
  const QuickFoodSuggestionCard({super.key, required this.food});

  final FrequentFood food;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final notifier = context.read<AddConsumptionNotifier>();

    return Container(
      key: const Key('quickSuggestion'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lightbulb_outline_rounded, size: 19, color: AppColors.navy800),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: food.productName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' sudah ${food.count}× dicatat dalam 2 minggu terakhir. Simpan ke Catat Cepat?'),
                    ],
                  ),
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.navy800, fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            children: [
              TextButton(
                key: const Key('quickSuggestionDismiss'),
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                onPressed: () => notifier.dismissSuggestion(food.productName),
                child: const Text('Nanti saja'),
              ),
              TextButton(
                key: const Key('quickSuggestionAccept'),
                onPressed: () => _pinSuggestion(context, food),
                child: const Text('Simpan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Halaman "Lihat semua" Catat Cepat: cari, catat ulang, lepas dari daftar, dan saran.
class QuickFoodsScreen extends StatefulWidget {
  const QuickFoodsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/quick-foods'),
      builder: (_) => const QuickFoodsScreen(),
    );
  }

  @override
  State<QuickFoodsScreen> createState() => _QuickFoodsScreenState();
}

class _QuickFoodsScreenState extends State<QuickFoodsScreen> {
  String _query = '';

  Future<void> _remove(FrequentFood food) async {
    final notifier = context.read<AddConsumptionNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    final removed = await notifier.unpinQuickFood(food.productName);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            removed ? AddConsumptionNotifier.unpinnedText(food.productName) : AddConsumptionNotifier.quickFoodErrorText,
          ),
          duration: const Duration(seconds: 5),
          persist: false,
          action: removed
              ? SnackBarAction(
                  label: 'Urungkan',
                  onPressed: () => notifier.pinQuickFood(
                    productName: food.productName,
                    sodiumMg: food.sodiumMg,
                    source: food.source,
                    barcode: food.barcode,
                  ),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AddConsumptionNotifier>().state;
    final textTheme = Theme.of(context).textTheme;
    final query = foodNameKey(_query);
    final foods = state.frequentFoods.where((food) => foodNameKey(food.productName).contains(query)).toList();
    final suggestions = state.quickSuggestions;
    final padding = adaptivePadding(context, base: 20);

    return Scaffold(
      appBar: subpageAppBar('Catat Cepat'),
      body: ListView(
        padding: padding.copyWith(top: 4, bottom: 40),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Text(
            'Makanan yang Anda simpan untuk dicatat lagi dengan sekali ketuk.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (state.frequentFoods.isNotEmpty) ...[
            TextField(
              key: const Key('quickFoodsSearch'),
              onChanged: (value) => setState(() => _query = value),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari makanan',
                prefixIcon: Icon(Icons.search_rounded),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (state.frequentFoods.isEmpty)
            const Card(
              child: StateMessage(
                icon: Icons.bolt_rounded,
                title: 'Catat Cepat Masih Kosong',
                message:
                    'Aktifkan "Simpan ke Catat Cepat" saat Input Manual atau setelah memindai barcode, '
                    'atau simpan dari saran di bawah.',
              ),
            )
          else if (foods.isEmpty)
            Card(
              child: StateMessage(
                icon: Icons.search_off_rounded,
                title: 'Tidak Ada yang Cocok',
                message: 'Tidak ada makanan bernama "${_query.trim()}" di Catat Cepat.',
              ),
            )
          else
            GroupedCard(
              children: [
                for (final food in foods)
                  _QuickFoodRow(
                    food: food,
                    isSubmitting: state.isSubmitting,
                    onLog: () => logQuickFood(context, food),
                    onRemove: () => _remove(food),
                  ),
              ],
            ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 28),
            const SectionHeader(title: 'Sering Anda Catat', subtitle: 'Belum disimpan ke Catat Cepat'),
            GroupedCard(
              children: [
                for (final food in suggestions) _SuggestionRow(food: food, onPin: () => _pinSuggestion(context, food)),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Saran muncul untuk makanan yang dicatat minimal 3 kali dalam 2 minggu terakhir.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _QuickFoodRow extends StatelessWidget {
  const _QuickFoodRow({required this.food, required this.isSubmitting, required this.onLog, required this.onRemove});

  final FrequentFood food;
  final bool isSubmitting;
  final VoidCallback onLog;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sodium = formatSodiumMg(food.sodiumMg);
    final detail = food.count == 0 ? sodium : '$sodium · ${food.count}× dicatat';

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 4, top: 12, bottom: 12),
      child: Row(
        children: [
          FoodAvatar(name: food.productName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(detail, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            key: Key('quickFoodLog-${food.productName}'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
            ),
            onPressed: isSubmitting ? null : onLog,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text('Catat', semanticsLabel: 'Catat ${food.productName}'),
          ),
          IconButton(
            key: Key('quickFoodRemove-${food.productName}'),
            tooltip: 'Hapus ${food.productName} dari Catat Cepat',
            style: IconButton.styleFrom(foregroundColor: AppColors.muted),
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.food, required this.onPin});

  final FrequentFood food;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          FoodAvatar(name: food.productName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text('${formatSodiumMg(food.sodiumMg)} · ${food.count}× dicatat', style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            key: Key('quickFoodPin-${food.productName}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
            ),
            onPressed: onPin,
            icon: const Icon(Icons.bolt_rounded, size: 16),
            label: Text('Simpan', semanticsLabel: 'Simpan ${food.productName} ke Catat Cepat'),
          ),
        ],
      ),
    );
  }
}
