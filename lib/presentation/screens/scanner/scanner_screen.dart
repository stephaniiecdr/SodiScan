import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/validation/product_rules.dart';
import 'scan_result.dart';

Future<ScanResult?> scanBarcode(BuildContext context) {
  final scan = context.read<ScanBarcode?>() ?? ScannerScreen.open;
  return scan(context);
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  static Future<ScanResult?> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<ScanResult>(
        settings: const RouteSettings(name: '/scanner'),
        builder: (_) => const ScannerScreen(),
      ),
    );
  }

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE],
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim();
      if (code != null && validateBarcode(code) == null) {
        _handled = true;
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(ScanResult.barcode(code));
        return;
      }
    }
  }

  void _typeManually() => Navigator.of(context).pop(const ScanResult.manualEntry());

  @override
  Widget build(BuildContext context) {
    final roundButton = IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.12),
      foregroundColor: Colors.white,
      fixedSize: const Size(42, 42),
    );

    return Scaffold(
      backgroundColor: AppColors.navy950,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        centerTitle: true,
        leadingWidth: 64,
        // Center agar tombol tetap bulat, tidak melar mengikuti tinggi toolbar.
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: IconButton(
              tooltip: 'Tutup',
              style: roundButton,
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        title: const Text(
          'Pindai Barcode',
          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (_, scanner, _) =>
                TorchButton(torchState: scanner.torchState, onPressed: _controller.toggleTorch, style: roundButton),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  placeholderBuilder: (_) => const ScannerStatusView.loading(),
                  errorBuilder: (_, error) => ScannerStatusView.error(
                    error: error.errorCode,
                    onRetry: _controller.start,
                    onTypeManually: _typeManually,
                  ),
                ),
                const IgnorePointer(child: _ScanFrame()),
              ],
            ),
          ),
          _TypeBarcodeSheet(onTap: _typeManually),
        ],
      ),
    );
  }
}

/// Lembar putih di bawah kamera untuk beralih ke pengetikan kode barcode.
class _TypeBarcodeSheet extends StatelessWidget {
  const _TypeBarcodeSheet({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Atau masukkan kode barcode', style: textTheme.labelLarge?.copyWith(color: AppColors.navy900)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('typeBarcodeButton'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.canvas,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  foregroundColor: AppColors.muted,
                  textStyle: textTheme.bodyLarge,
                ),
                onPressed: onTap,
                icon: const Icon(Icons.keyboard_alt_outlined, size: 20),
                label: const Text('Ketik Barcode'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TorchButton extends StatelessWidget {
  const TorchButton({super.key, required this.torchState, required this.onPressed, this.style});

  final TorchState torchState;
  final VoidCallback onPressed;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) {
    final isOn = torchState == TorchState.on;
    final isUnavailable = torchState == TorchState.unavailable;
    final onStyle = IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.navy900,
      fixedSize: const Size(42, 42),
    );

    return IconButton(
      key: const Key('torchButton'),
      tooltip: isUnavailable
          ? 'Senter tidak tersedia'
          : isOn
          ? 'Matikan senter'
          : 'Nyalakan senter',
      isSelected: isOn,
      style: isOn && style != null ? onStyle : style,
      icon: const Icon(Icons.flashlight_off_outlined, size: 20),
      selectedIcon: const Icon(Icons.flashlight_on_rounded, size: 20),
      onPressed: isUnavailable ? null : onPressed,
    );
  }
}

/// Bingkai pindai dengan sudut melengkung, latar luar digelapkan, dan garis pindai bergerak.
class _ScanFrame extends StatefulWidget {
  const _ScanFrame();

  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame> with SingleTickerProviderStateMixin {
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Persegi panjang lebar mengikuti bentuk barcode kemasan (EAN/UPC) yang memanjang ke samping.
    final frameWidth = math.min(340.0, MediaQuery.sizeOf(context).width - 40);
    final frameHeight = (frameWidth * 0.56).clamp(150.0, 190.0);
    const radius = 24.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: _MaskPainter(frameSize: Size(frameWidth, frameHeight), radius: radius),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: frameWidth,
                height: frameHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _CornerPainter(radius: radius)),
                    ),
                    AnimatedBuilder(
                      animation: _line,
                      builder: (_, _) => Positioned(
                        left: 24,
                        right: 24,
                        top: 12 + (frameHeight - 26) * Curves.easeInOut.transform(_line.value),
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: const Color(0xFF5FD99A),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: const [BoxShadow(color: Color(0x995FD99A), blurRadius: 16, spreadRadius: 3)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Arahkan kamera ke barcode kemasan',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MaskPainter extends CustomPainter {
  _MaskPainter({required this.frameSize, required this.radius});

  final Size frameSize;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    // Bingkai berada sedikit di atas tengah karena teks petunjuk ada di bawahnya.
    final center = Offset(size.width / 2, size.height / 2 - 23);
    final hole = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: frameSize.width, height: frameSize.height),
      Radius.circular(radius),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(hole);
    canvas.drawPath(path, Paint()..color = const Color(0x8C050A14));
  }

  @override
  bool shouldRepaint(covariant _MaskPainter oldDelegate) => oldDelegate.frameSize != frameSize;
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 36.0;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final r = Radius.circular(radius);
    final w = size.width;
    final h = size.height;

    canvas
      ..drawPath(
        Path()
          ..moveTo(0, arm)
          ..lineTo(0, radius)
          ..arcToPoint(Offset(radius, 0), radius: r)
          ..lineTo(arm, 0),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(w - arm, 0)
          ..lineTo(w - radius, 0)
          ..arcToPoint(Offset(w, radius), radius: r)
          ..lineTo(w, arm),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(w, h - arm)
          ..lineTo(w, h - radius)
          ..arcToPoint(Offset(w - radius, h), radius: r)
          ..lineTo(w - arm, h),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(arm, h)
          ..lineTo(radius, h)
          ..arcToPoint(Offset(0, h - radius), radius: r)
          ..lineTo(0, h - arm),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) => false;
}

class ScannerStatusView extends StatelessWidget {
  const ScannerStatusView.loading({super.key}) : error = null, onRetry = null, onTypeManually = null;

  const ScannerStatusView.error({
    super.key,
    required MobileScannerErrorCode this.error,
    required this.onRetry,
    required this.onTypeManually,
  });

  final MobileScannerErrorCode? error;
  final VoidCallback? onRetry;
  final VoidCallback? onTypeManually;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (error) {
      null => (Icons.photo_camera_outlined, 'Menyiapkan kamera...', ''),
      MobileScannerErrorCode.permissionDenied => (
        Icons.no_photography_outlined,
        'Izin Kamera Ditolak',
        'Izinkan akses kamera agar SodiScan dapat memindai barcode. '
            'Jika sudah ditolak permanen, buka Pengaturan HP > Aplikasi > SodiScan > Izin.',
      ),
      MobileScannerErrorCode.unsupported => (
        Icons.videocam_off_outlined,
        'Kamera Tidak Tersedia',
        'Perangkat ini tidak mendukung pemindaian kamera. Ketik kode barcode secara manual.',
      ),
      _ => (Icons.error_outline, 'Kamera Gagal Dibuka', 'Tutup aplikasi lain yang memakai kamera, lalu coba lagi.'),
    };

    return ColoredBox(
      color: AppColors.navy950,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error == null)
                const CircularProgressIndicator(color: Colors.white)
              else
                Icon(icon, size: 56, color: Colors.white),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (error != MobileScannerErrorCode.unsupported)
                      FilledButton.icon(
                        key: const Key('scannerRetryButton'),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba Lagi'),
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      onPressed: onTypeManually,
                      icon: const Icon(Icons.keyboard),
                      label: const Text('Ketik Barcode'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
