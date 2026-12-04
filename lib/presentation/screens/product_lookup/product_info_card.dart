import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/risk_status.dart';
import '../../widgets/risk_status_badge.dart';

class ProductInfoCard extends StatelessWidget {
  const ProductInfoCard({super.key, required this.product});

  final Product product;

  /// Kepadatan natrium per 100 g: > 600 mg tinggi, > 120 mg sedang, selebihnya rendah.
  (String, RiskStatus)? get _density {
    final per100 = product.sodiumPer100gMg;
    if (per100 == null) return null;
    if (per100 > 600) return ('Natrium tinggi', RiskStatus.danger);
    if (per100 > 120) return ('Natrium sedang', RiskStatus.nearLimit);
    return ('Natrium rendah', RiskStatus.safe);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final density = _density;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: const Icon(Icons.inventory_2_outlined, color: AppColors.navy700, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: textTheme.titleLarge?.copyWith(fontSize: 18, height: 1.3)),
                      if (product.brand != null)
                        Text(
                          product.brand!,
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontSize: 13),
                        ),
                      if (density != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: riskStatusTint(density.$2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            density.$1,
                            style: textTheme.labelSmall?.copyWith(
                              color: riskStatusColor(density.$2),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (product.isFromHistory) ...[
              const SizedBox(height: 14),
              const Chip(
                key: Key('fromHistoryChip'),
                avatar: Icon(Icons.history_rounded, size: 18),
                label: Text('Dari catatan Anda'),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(height: 4),
              Text(
                'Nilai natrium diambil dari Input Manual terakhir Anda untuk barcode ini.',
                style: textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            const Divider(),
            _InfoRow(label: 'Takaran saji', value: product.servingSize ?? '-'),
            const Divider(),
            _InfoRow(label: 'Natrium per saji', value: _sodium(product.sodiumPerServingMg)),
            const Divider(),
            _InfoRow(label: 'Natrium per 100 g', value: _sodium(product.sodiumPer100gMg)),
            const Divider(),
            _InfoRow(label: 'Barcode', value: product.barcode),
          ],
        ),
      ),
    );
  }

  String _sodium(double? value) => value == null ? '-' : formatSodiumMg(value);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
