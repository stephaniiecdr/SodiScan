import 'package:flutter/material.dart';

import '../../domain/entities/risk_status.dart';

/// Warna teks status di atas permukaan terang.
Color riskStatusColor(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => const Color(0xFF137446),
    RiskStatus.nearLimit => const Color(0xFF9E4F0A),
    RiskStatus.danger => const Color(0xFFB02222),
  };
}

/// Warna solid untuk batang progres, grafik, dan titik status.
Color riskStatusSolid(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => const Color(0xFF1FA463),
    RiskStatus.nearLimit => const Color(0xFFEE8A2A),
    RiskStatus.danger => const Color(0xFFE04646),
  };
}

/// Versi terang dari warna status, dipakai di atas latar navy (kartu ringkasan, layar gelap).
Color riskStatusAccent(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => const Color(0xFF5FD99A),
    RiskStatus.nearLimit => const Color(0xFFFFB467),
    RiskStatus.danger => const Color(0xFFFF8C8C),
  };
}

/// Latar lembut untuk badge dan kotak info status di atas permukaan terang.
Color riskStatusTint(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => const Color(0xFFE6F5EC),
    RiskStatus.nearLimit => const Color(0xFFFFF0DD),
    RiskStatus.danger => const Color(0xFFFDEAEA),
  };
}

IconData riskStatusIcon(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => Icons.check_circle_outline_rounded,
    RiskStatus.nearLimit => Icons.warning_amber_rounded,
    RiskStatus.danger => Icons.warning_amber_rounded,
  };
}

String riskStatusLabel(RiskStatus status) {
  return switch (status) {
    RiskStatus.safe => 'Aman',
    RiskStatus.nearLimit => 'Mendekati Batas',
    RiskStatus.danger => 'Bahaya',
  };
}

/// Pil status berisi titik warna dan label, seperti di desain.
class RiskStatusBadge extends StatelessWidget {
  const RiskStatusBadge({super.key, required this.status, this.onDark = false, this.small = false});

  final RiskStatus status;

  /// `true` saat badge berada di atas latar gelap seperti kartu ringkasan harian.
  final bool onDark;

  /// Versi kecil untuk baris padat (kartu ringkasan, footer form).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final label = riskStatusLabel(status);
    final foreground = onDark ? riskStatusAccent(status) : riskStatusColor(status);
    final background = onDark ? Colors.white.withValues(alpha: 0.1) : riskStatusTint(status);
    final dot = onDark ? riskStatusAccent(status) : riskStatusSolid(status);

    return Semantics(
      label: 'Status risiko: $label',
      excludeSemantics: true,
      child: Container(
        padding: small
            ? const EdgeInsets.symmetric(horizontal: 9, vertical: 3)
            : const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: small ? 11 : 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Batang progres tipis berwarna status, dipakai di kartu riwayat dan pratinjau.
class RiskProgressBar extends StatelessWidget {
  const RiskProgressBar({super.key, required this.value, required this.status, this.height = 6, this.track});

  final double value;
  final RiskStatus status;
  final double height;
  final Color? track;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: height,
          backgroundColor: track,
          color: riskStatusSolid(status),
        ),
      ),
    );
  }
}
