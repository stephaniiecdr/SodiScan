// Interaksi UI redesign yang sebelumnya hanya dicek lewat render:
// ketuk batang grafik Riwayat, time picker jam konsumsi, dan tombol −/+ (target harian & porsi).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sodiscan/domain/entities/food_consumption.dart';
import 'package:sodiscan/domain/repositories/settings_repository.dart';
import 'package:sodiscan/domain/services/device_authenticator.dart';
import 'package:sodiscan/domain/services/notification_service.dart';
import 'package:sodiscan/domain/usecases/record_consumption.dart';
import 'package:sodiscan/presentation/screens/history/history_screen.dart';
import 'package:sodiscan/presentation/screens/scanner/scan_result.dart';
import 'package:sodiscan/presentation/screens/settings/settings_screen.dart';

import '../helpers/fake_consumption_repository.dart';
import '../helpers/fake_device_services.dart';
import '../helpers/pump_home_app.dart';

FoodConsumption _eaten(String id, String name, int daysAgo) => FoodConsumption(
  id: id,
  productName: name,
  sodiumMg: 600,
  source: ConsumptionSource.manual,
  consumedAt: fixedNow.subtract(Duration(days: daysAgo)),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Grafik Riwayat', () {
    testWidgets('mengetuk batang hari menggulir ke kartu hari tersebut', (tester) async {
      // Kamis 1 Okt (hari ini) sampai Senin 28 Sep: kartu Senin awalnya di luar layar.
      final repository = FakeConsumptionRepository(
        items: [
          indomieConsumption(),
          _eaten('rab', 'Roti Rabu', 1),
          _eaten('sel', 'Roti Selasa', 2),
          _eaten('sen', 'Roti Senin', 3),
        ],
      );
      await pumpHomeApp(tester, repository: repository);
      await tester.tap(find.byKey(const Key('openHistoryButton')));
      await tester.pumpAndSettle();

      final mondayCard = find.byKey(Key('historyDay-${DateTime(2026, 9, 28).toIso8601String()}'));
      expect(mondayCard, findsNothing);

      await tester.tap(find.text('Sen'));
      await tester.pumpAndSettle();

      expect(mondayCard, findsOneWidget);
      final rect = tester.getRect(mondayCard);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.top, lessThan(phonePortrait.height));
      expect(find.text('Roti Senin'), findsOneWidget);
    });

    testWidgets('grafik menampilkan rata-rata dan jumlah hari dalam batas', (tester) async {
      final repository = FakeConsumptionRepository(
        items: [
          indomieConsumption(),
          _eaten('rab', 'Roti Rabu', 1),
          FoodConsumption(
            id: 'sosis',
            productName: 'Sosis',
            sodiumMg: 2400,
            source: ConsumptionSource.manual,
            consumedAt: fixedNow.subtract(const Duration(days: 2)),
          ),
        ],
      );
      await pumpHomeApp(tester, repository: repository);
      await tester.tap(find.byKey(const Key('openHistoryButton')));
      await tester.pumpAndSettle();

      // (750 + 600 + 2400) / 3 hari tercatat = 1250 mg; 2 hari tidak melewati 2000 mg.
      // Hari ini Kamis, jadi minggu ini baru berjalan 5 hari (Minggu–Kamis).
      expect(find.text('1250 mg'), findsOneWidget);
      expect(find.text('2 dari 5 hari'), findsOneWidget);
    });
  });

  group('Grafik Riwayat per minggu kalender (Minggu–Sabtu)', () {
    Future<void> openHistory(WidgetTester tester, List<FoodConsumption> items) async {
      await pumpHomeApp(tester, repository: FakeConsumptionRepository(items: items));
      await tester.tap(find.byKey(const Key('openHistoryButton')));
      await tester.pumpAndSettle();
    }

    String weekRange(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('historyWeekRange'))).data!;

    IconButton arrow(WidgetTester tester, String key) => tester.widget<IconButton>(find.byKey(Key(key)));

    testWidgets('grafik menampilkan Minggu sampai Sabtu minggu ini, termasuk hari yang belum lewat', (tester) async {
      // Hari ini Kamis 1 Okt 2026; catatan hanya hari Senin 28 Sep.
      await openHistory(tester, [_eaten('sen', 'Roti Senin', 3)]);

      expect(weekRange(tester), '27 Sep – 3 Okt 2026');
      final labels = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
      final xs = [for (final day in labels) tester.getCenter(find.text(day)).dx];
      expect(xs, orderedEquals([...xs]..sort()), reason: 'urutan hari Minggu di kiri sampai Sabtu di kanan');
      // Rata-rata hanya dari hari yang tercatat; hari kosong tidak dihitung "dalam batas".
      expect(find.text('600 mg'), findsWidgets);
      expect(find.text('1 dari 5 hari'), findsOneWidget);
    });

    testWidgets('panah: minggu berikutnya nonaktif di minggu ini, sebelumnya hanya aktif jika ada data lama', (
      tester,
    ) async {
      await openHistory(tester, [indomieConsumption()]);

      expect(arrow(tester, 'historyNextWeek').onPressed, isNull);
      expect(arrow(tester, 'historyPreviousWeek').onPressed, isNull);
    });

    testWidgets('mundur ke minggu lalu menampilkan catatan minggu tersebut, lalu maju lagi', (tester) async {
      // Senin 21 Sep ada di minggu 20–26 Sep.
      await openHistory(tester, [indomieConsumption(), _eaten('lama', 'Roti Lama', 10)]);
      expect(find.text('750 mg'), findsWidgets);

      await tester.tap(find.byKey(const Key('historyPreviousWeek')));
      await tester.pumpAndSettle();

      expect(weekRange(tester), '20 Sep – 26 Sep 2026');
      expect(find.text('1 dari 7 hari'), findsOneWidget);
      expect(arrow(tester, 'historyPreviousWeek').onPressed, isNull);
      expect(arrow(tester, 'historyNextWeek').onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('historyNextWeek')));
      await tester.pumpAndSettle();

      expect(weekRange(tester), '27 Sep – 3 Okt 2026');
      expect(find.text('1 dari 5 hari'), findsOneWidget);
    });

    test('awal minggu selalu hari Minggu', () {
      expect(startOfWeek(DateTime(2026, 10, 1)), DateTime(2026, 9, 27)); // Kamis -> Minggu
      expect(startOfWeek(DateTime(2026, 9, 27)), DateTime(2026, 9, 27)); // Minggu tetap
      expect(startOfWeek(DateTime(2026, 10, 3)), DateTime(2026, 9, 27)); // Sabtu -> Minggu sebelumnya
    });
  });

  group('Time picker jam konsumsi', () {
    Future<void> openManualAndPick(WidgetTester tester, {required String hour, required String minute}) async {
      await tester.tap(find.byKey(const Key('manualInputButton')));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.byKey(const Key('consumedTimeField')));
      await tester.tap(find.byKey(const Key('consumedTimeField')));
      await tester.pumpAndSettle();

      // Pindah dari jam analog ke mode ketik agar jam bisa diisi langsung.
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
      await tester.enterText(fields.at(0), hour);
      await tester.enterText(fields.at(1), minute);
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
    }

    testWidgets('memilih jam lebih awal menyimpan catatan dengan jam tersebut', (tester) async {
      final repository = FakeConsumptionRepository();
      await pumpHomeApp(tester, repository: repository);

      await openManualAndPick(tester, hour: '07', minute: '15');
      expect(find.text('Hari ini · 07:15'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('productNameField')), 'Roti');
      await tester.enterText(find.byKey(const Key('sodiumField')), '260');
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();

      expect(repository.items.single.consumedAt, DateTime(2026, 10, 1, 7, 15));
    });

    testWidgets('jam yang melewati waktu sekarang ditolak dan jam tetap "Sekarang"', (tester) async {
      await pumpHomeApp(tester, repository: FakeConsumptionRepository());

      await openManualAndPick(tester, hour: '13', minute: '00');

      expect(find.text(consumedAtInFutureMessage), findsOneWidget);
      expect(find.text('Sekarang · 12:30'), findsOneWidget);
    });

    testWidgets('tombol Sekarang mengembalikan jam pilihan ke jam sekarang', (tester) async {
      await pumpHomeApp(tester, repository: FakeConsumptionRepository());

      await openManualAndPick(tester, hour: '08', minute: '00');
      await tester.tap(find.byKey(const Key('consumedTimeReset')));
      await tester.pumpAndSettle();

      expect(find.text('Sekarang · 12:30'), findsOneWidget);
      expect(find.byKey(const Key('consumedTimeReset')), findsNothing);
    });
  });

  group('Tombol −/+ target natrium harian', () {
    late FakeSettingsRepository settings;

    Future<void> openLimitSheet(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SettingsRepository>.value(value: settings),
            Provider<DeviceAuthenticator>.value(value: FakeDeviceAuthenticator()),
            Provider<NotificationService>.value(value: FakeNotificationService()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(SettingsScreen.route(context)),
                  child: const Text('buka'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dailyLimitTile')));
      await tester.pumpAndSettle();
    }

    String fieldText(WidgetTester tester) =>
        tester.widget<TextFormField>(find.byKey(const Key('dailyLimitField'))).controller!.text;

    setUp(() => settings = FakeSettingsRepository());

    testWidgets('tambah dan kurangi 100 mg lalu simpan', (tester) async {
      await openLimitSheet(tester);

      await tester.tap(find.byTooltip('Tambah 100 mg'));
      await tester.pump();
      expect(fieldText(tester), '2100');

      await tester.tap(find.byTooltip('Kurangi 100 mg'));
      await tester.tap(find.byTooltip('Kurangi 100 mg'));
      await tester.pump();
      expect(fieldText(tester), '1900');

      await tester.tap(find.byKey(const Key('saveDailyLimitButton')));
      await tester.pumpAndSettle();
      expect(settings.settings.dailyLimitMg, 1900);
    });

    testWidgets('tidak bisa melewati batas atas 3000 mg dan batas bawah 1000 mg', (tester) async {
      settings.settings = const AppSettings(dailyLimitMg: 3000);
      await openLimitSheet(tester);

      await tester.tap(find.byTooltip('Tambah 100 mg'));
      await tester.pump();
      expect(fieldText(tester), '3000');

      await tester.enterText(find.byKey(const Key('dailyLimitField')), '1000');
      await tester.tap(find.byTooltip('Kurangi 100 mg'));
      await tester.pump();
      expect(fieldText(tester), '1000');
    });
  });

  group('Stepper porsi di hasil pindai', () {
    Future<void> openProduct(WidgetTester tester) async {
      await pumpHomeApp(
        tester,
        repository: FakeConsumptionRepository(),
        scanResult: const ScanResult.barcode('089686010947'),
      );
      await tester.tap(find.byKey(const Key('scanBarcodeButton')));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.byTooltip('Tambah porsi'));
    }

    testWidgets('tombol + dan − mengubah porsi per 0,5 dan memperbarui perkiraan natrium', (tester) async {
      await openProduct(tester);

      await tester.tap(find.byTooltip('Tambah porsi'));
      await tester.pump();
      expect(find.text('0,5'), findsOneWidget);
      expect(find.text('Perkiraan natrium: 375 mg'), findsOneWidget);

      await tester.tap(find.byTooltip('Tambah porsi'));
      await tester.pump();
      expect(find.text('Perkiraan natrium: 750 mg'), findsOneWidget);

      await tester.tap(find.byTooltip('Kurangi porsi'));
      await tester.pump();
      expect(find.text('Perkiraan natrium: 375 mg'), findsOneWidget);
    });

    testWidgets('tombol − nonaktif di porsi terkecil, dan chip porsi mengisi jumlah', (tester) async {
      await openProduct(tester);

      expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove_rounded)).onPressed, isNull);

      await tester.tap(find.text('2 porsi'));
      await tester.pump();
      expect(find.text('Perkiraan natrium: 1500 mg'), findsOneWidget);
    });
  });
}
