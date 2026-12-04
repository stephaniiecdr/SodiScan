import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/sodium_format.dart';
import '../../domain/entities/food_consumption.dart';
import 'adaptive_layout.dart';
import 'section_card.dart';

String consumptionSourceLabel(ConsumptionSource source) {
  return switch (source) {
    ConsumptionSource.scan => 'Pindai barcode',
    ConsumptionSource.manual => 'Input manual',
  };
}

/// Jam konsumsi dalam format 24 jam, misalnya "07:05".
String formatClock(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}';
}

/// Satu baris catatan konsumsi: ikon makanan, nama, jam · sumber, dan jumlah natrium.
class ConsumptionTile extends StatelessWidget {
  const ConsumptionTile({super.key, required this.consumption, this.onEdit, this.onDelete, this.subtitle});

  final FoodConsumption consumption;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// Mengganti keterangan bawaan "jam · sumber", misalnya dengan tanggal di layar sinkronisasi.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final time = formatClock(consumption.consumedAt);
    final sodiumText = formatSodiumMg(consumption.sodiumMg);
    final name = consumption.productName;
    // Teks besar: jumlah natrium pindah ke keterangan agar nama makanan tidak terjepit tombol.
    final largeText = isLargeText(context);
    final detail = subtitle ?? '$time · ${consumptionSourceLabel(consumption.source)}';
    final hasActions = onEdit != null || onDelete != null;
    final iconButtonStyle = IconButton.styleFrom(foregroundColor: AppColors.muted);

    return Padding(
      padding: EdgeInsets.only(left: 16, right: hasActions ? 4 : 16, top: 12, bottom: 12),
      child: Row(
        children: [
          FoodAvatar(name: name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  label: '$name, $sodiumText, pukul $time',
                  excludeSemantics: true,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(child: Text(largeText ? '$detail · $sodiumText' : detail, style: textTheme.bodySmall)),
              ],
            ),
          ),
          if (!largeText) ...[const SizedBox(width: 8), ExcludeSemantics(child: SodiumAmount(consumption.sodiumMg))],
          if (hasActions) const SizedBox(width: 2),
          if (onEdit != null)
            IconButton(
              key: Key('editConsumption-${consumption.id}'),
              tooltip: 'Ubah $name',
              style: iconButtonStyle,
              icon: const Icon(Icons.edit_outlined, size: 19),
              onPressed: onEdit,
            ),
          if (onDelete != null)
            IconButton(
              key: Key('deleteConsumption-${consumption.id}'),
              tooltip: 'Hapus $name',
              style: iconButtonStyle,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
