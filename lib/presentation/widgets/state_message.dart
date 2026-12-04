import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Nada warna lingkaran ikon pada [StateMessage].
enum StateTone { neutral, warning, danger, success }

class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon = Icons.refresh_rounded,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.secondaryActionIcon = Icons.edit_note_rounded,
    this.tone = StateTone.neutral,
    this.footnote,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData actionIcon;

  /// Aksi alternatif, misalnya Input Manual di samping Coba Lagi.
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData secondaryActionIcon;

  final StateTone tone;

  /// Catatan kecil di bawah tombol, misalnya "Catatan tetap tersimpan aman di HP Anda."
  final String? footnote;

  bool get _hasAction => actionLabel != null && onAction != null;
  bool get _hasSecondaryAction => secondaryActionLabel != null && onSecondaryAction != null;

  (Color, Color) get _colors => switch (tone) {
    StateTone.neutral => (AppColors.navy50, AppColors.navy700),
    StateTone.warning => (const Color(0xFFFFF0DD), const Color(0xFF9E4F0A)),
    StateTone.danger => (AppColors.dangerSoft, AppColors.danger),
    StateTone.success => (const Color(0xFFE6F5EC), const Color(0xFF137446)),
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (background, foreground) = _colors;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: foreground),
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(title, style: textTheme.titleLarge?.copyWith(fontSize: 17), textAlign: TextAlign.center),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
                textAlign: TextAlign.center,
              ),
              if (_hasAction || _hasSecondaryAction) ...[
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (_hasAction)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                        onPressed: onAction,
                        icon: Icon(actionIcon, size: 18),
                        label: Text(actionLabel!),
                      ),
                    if (_hasSecondaryAction)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                        onPressed: onSecondaryAction,
                        icon: Icon(secondaryActionIcon, size: 18),
                        label: Text(secondaryActionLabel!),
                      ),
                  ],
                ),
              ],
              if (footnote != null) ...[
                const SizedBox(height: 18),
                Text(footnote!, style: textTheme.bodySmall, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
