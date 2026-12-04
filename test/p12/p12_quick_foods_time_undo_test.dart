import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:sodiscan/core/errors/failures.dart';
import 'package:sodiscan/data/repositories/quick_food_repository_impl.dart';
import 'package:sodiscan/domain/entities/food_consumption.dart';
import 'package:sodiscan/domain/usecases/delete_consumption.dart';
import 'package:sodiscan/domain/usecases/get_daily_summary.dart';
import 'package:sodiscan/domain/usecases/manage_quick_foods.dart';
import 'package:sodiscan/domain/usecases/record_consumption.dart';
import 'package:sodiscan/domain/usecases/update_consumption.dart';
import 'package:sodiscan/presentation/providers/add_consumption_notifier.dart';
import 'package:sodiscan/presentation/screens/scanner/scan_result.dart';

import '../helpers/fake_consumption_repository.dart';
import '../helpers/pump_home_app.dart';

FoodConsumption _eaten(String id, String name, {required Duration ago, double sodium = 800}) {
  return FoodConsumption(
    id: id,
    productName: name,
    sodiumMg: sodium,
    source: ConsumptionSource.manual,
    consumedAt: fixedNow.subtract(ago),
  );
}

/// Bakso dicatat 3 kali dalam 14 hari terakhir: memenuhi syarat saran.
List<FoodConsumption> _frequentBakso() => [
  for (var day = 1; day <= 3; day++) _eaten('bakso-$day', 'Bakso', ago: Duration(days: day)),
];

/// Menggulir sampai widget terlihat (termasuk yang belum dibangun karena di luar layar) sebelum diketuk.
Future<void> scrollTo(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key), skipOffstage: false));
  await tester.pumpAndSettle();
}

void main() {
  group('Catat Cepat manual dengan saran (ManageQuickFoods)', () {
    late FakeConsumptionRepository history;
    late FakeQuickFoodRepository quick;

    ManageQuickFoods build() => ManageQuickFoods(quick, history, clock: () => fixedNow);

    setUp(() {
      history = FakeConsumptionRepository();
      quick = FakeQuickFoodRepository();
    });

    test('hanya makanan yang disimpan yang masuk daftar, meski makanan lain sering dicatat', () async {
      history.items.addAll(_frequentBakso());
      quick.foods['roti'] = quickFood('Roti', sodiumMg: 260);

      final foods = await build().list();

      expect(foods.map((food) => food.productName), ['Roti']);
      expect(foods.single.count, 0);
    });

    test('jumlah dicatat dihitung dari riwayat dan daftar diurutkan dari yang paling sering', () async {
      history.items.addAll([..._frequentBakso(), indomieConsumption()]);
      quick
        ..foods['indomie mi goreng'] = indomieQuickFood()
        ..foods['bakso'] = quickFood('Bakso', sodiumMg: 800);

      final foods = await build().list();

      expect(foods.map((food) => food.productName), ['Bakso', 'Indomie Mi Goreng']);
      expect(foods.first.count, 3);
    });

    test('saran muncul untuk makanan yang dicatat minimal 3 kali dalam 14 hari', () async {
      history.items.addAll([
        ..._frequentBakso(),
        _eaten('roti-1', 'Roti', ago: const Duration(days: 1)),
        _eaten('roti-2', 'Roti', ago: const Duration(days: 2)),
      ]);

      final suggestions = await build().suggestions();

      expect(suggestions.map((food) => food.productName), ['Bakso']);
      expect(suggestions.single.count, 3);
    });

    test('catatan lebih dari 14 hari lalu tidak dihitung untuk saran', () async {
      history.items.addAll([
        _eaten('lama-1', 'Bakso', ago: const Duration(days: 20)),
        _eaten('lama-2', 'Bakso', ago: const Duration(days: 30)),
        _eaten('baru', 'Bakso', ago: const Duration(days: 1)),
      ]);

      expect(await build().suggestions(), isEmpty);
    });

    test('makanan yang sudah disimpan atau sarannya ditolak tidak disarankan lagi', () async {
      history.items.addAll([
        ..._frequentBakso(),
        for (var day = 1; day <= 3; day++) _eaten('soto-$day', 'Soto', ago: Duration(days: day)),
      ]);
      final manage = build();

      await manage.pin(productName: 'bakso', sodiumMg: 800);
      await manage.dismissSuggestion('Soto');

      expect(await manage.suggestions(), isEmpty);
    });

    test('menyimpan ulang makanan yang pernah ditolak menghapus tanda tolaknya', () async {
      final manage = build();
      await manage.dismissSuggestion('Bakso');

      await manage.pin(productName: 'Bakso', sodiumMg: 800);

      expect(quick.dismissed, isEmpty);
    });

    test('nama kosong ditolak saat disimpan', () async {
      await expectLater(build().pin(productName: '  ', sodiumMg: 800), throwsA(isA<ValidationFailure>()));
    });
  });

  group('Catat Cepat tersimpan di Hive', () {
    late Directory tempDir;

    Future<QuickFoodRepositoryImpl> open() async {
      Hive.init(tempDir.path);
      return QuickFoodRepositoryImpl(await Hive.openBox<dynamic>(QuickFoodRepositoryImpl.boxName));
    }

    setUp(() async => tempDir = await Directory.systemTemp.createTemp('sodiscan_quick_test'));

    tearDown(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('daftar dan saran yang ditolak tetap ada setelah aplikasi dibuka ulang', () async {
      var repository = await open();
      await repository.save(indomieQuickFood());
      await repository.save(quickFood('Roti', sodiumMg: 260));
      await repository.dismiss('Bakso');
      await repository.remove('roti');
      await Hive.close();

      repository = await open();
      final foods = await repository.getAll();

      expect(foods.single.productName, 'Indomie Mi Goreng');
      expect(foods.single.barcode, '089686010947');
      expect(foods.single.source, ConsumptionSource.scan);
      expect(await repository.getDismissedKeys(), {'bakso'});
    });
  });

  group('Jam konsumsi', () {
    test('makanan bisa dicatat dengan jam lebih awal hari ini', () async {
      final repository = FakeConsumptionRepository();
      final morning = DateTime(2026, 10, 1, 7, 15);

      final saved = await RecordConsumption(repository, clock: () => fixedNow)(
        productName: 'Roti',
        sodiumMg: 260,
        consumedAt: morning,
      );

      expect(saved.consumedAt, morning);
      expect(repository.items.single.consumedAt, morning);
    });

    test('tanpa jam pilihan, jam konsumsi = sekarang', () async {
      final saved = await RecordConsumption(FakeConsumptionRepository(), clock: () => fixedNow)(
        productName: 'Roti',
        sodiumMg: 260,
      );

      expect(saved.consumedAt, fixedNow);
    });

    test('jam yang melewati waktu sekarang ditolak', () async {
      final record = RecordConsumption(FakeConsumptionRepository(), clock: () => fixedNow);

      await expectLater(
        record(productName: 'Roti', sodiumMg: 260, consumedAt: fixedNow.add(const Duration(minutes: 5))),
        throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', consumedAtInFutureMessage)),
      );
    });

    testWidgets('UI: kolom Waktu bawaannya jam sekarang', (tester) async {
      await pumpHomeApp(tester, repository: FakeConsumptionRepository());
      await tester.tap(find.byKey(const Key('manualInputButton')));
      await tester.pumpAndSettle();

      expect(find.text('Sekarang · 12:30'), findsOneWidget);
    });
  });

  group('Urungkan setelah hapus', () {
    AddConsumptionNotifier buildNotifier(FakeConsumptionRepository repository, FakeQuickFoodRepository quick) {
      return AddConsumptionNotifier(
        getDailySummary: GetDailySummary(repository),
        recordConsumption: RecordConsumption(repository, clock: () => fixedNow),
        updateConsumption: UpdateConsumption(repository),
        deleteConsumption: DeleteConsumption(repository),
        quickFoods: ManageQuickFoods(quick, repository, clock: () => fixedNow),
        clock: () => fixedNow,
      );
    }

    test('undo menyimpan ulang catatan dengan id yang sama dan menghapus tombstone', () async {
      final repository = FakeConsumptionRepository(items: [indomieConsumption()]);
      final notifier = buildNotifier(repository, FakeQuickFoodRepository());
      await notifier.load();

      await notifier.delete('indomie-1');
      expect(await repository.getDeletedIds(), {'indomie-1'});

      expect(await notifier.undoDelete(indomieConsumption()), isTrue);
      expect(repository.items.single.id, 'indomie-1');
      expect(await repository.getDeletedIds(), isEmpty);
      expect(notifier.state.summary!.totalSodiumMg, 750);
    });

    test('undo gagal menampilkan pesan error', () async {
      final repository = FakeConsumptionRepository(items: [indomieConsumption()]);
      final notifier = buildNotifier(repository, FakeQuickFoodRepository());
      await notifier.load();
      await notifier.delete('indomie-1');
      repository.failSave = true;

      expect(await notifier.undoDelete(indomieConsumption()), isFalse);
      expect(notifier.state.deleteErrorMessage, AddConsumptionNotifier.undoErrorText);
    });

    test('submit dengan "Simpan ke Catat Cepat" ikut menyimpan makanan ke daftar', () async {
      final repository = FakeConsumptionRepository();
      final quick = FakeQuickFoodRepository();
      final notifier = buildNotifier(repository, quick);
      await notifier.load();

      await notifier.submit(productName: 'Bakso', sodiumMg: 800, saveToQuick: true);

      expect(quick.foods.keys, ['bakso']);
      expect(notifier.state.frequentFoods.single.productName, 'Bakso');
    });
  });

  group('UI Catat Cepat', () {
    testWidgets('Input Manual dengan toggle Simpan ke Catat Cepat menampilkan kartu di Beranda', (tester) async {
      final quick = FakeQuickFoodRepository();
      await pumpHomeApp(tester, repository: FakeConsumptionRepository(), quickFoods: quick);
      expect(find.byKey(const Key('quickAddHint')), findsOneWidget);

      await tester.tap(find.byKey(const Key('manualInputButton')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('productNameField')), 'Bakso');
      await tester.enterText(find.byKey(const Key('sodiumField')), '800');
      await scrollTo(tester, 'saveToQuickSwitch');
      await tester.tap(find.byKey(const Key('saveToQuickSwitch')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();

      expect(quick.foods.keys, ['bakso']);
      expect(find.byKey(const Key('quickAdd_0')), findsOneWidget);
      expect(find.byKey(const Key('quickAddHint')), findsNothing);
    });

    testWidgets('hasil pindai dengan toggle aktif ikut disimpan ke Catat Cepat', (tester) async {
      final quick = FakeQuickFoodRepository();
      await pumpHomeApp(
        tester,
        repository: FakeConsumptionRepository(),
        quickFoods: quick,
        scanResult: const ScanResult.barcode('089686010947'),
      );

      await tester.tap(find.byKey(const Key('scanBarcodeButton')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('amountField')), '1');
      await scrollTo(tester, 'saveToQuickSwitch');
      await tester.tap(find.byKey(const Key('saveToQuickSwitch')));
      await tester.pump();
      await scrollTo(tester, 'saveProductButton');
      await tester.tap(find.byKey(const Key('saveProductButton')));
      await tester.pumpAndSettle();

      expect(quick.foods.values.single.productName, 'Indomie Mi Goreng');
      expect(quick.foods.values.single.barcode, '089686010947');
    });

    testWidgets('saran: Simpan memindahkan makanan ke Catat Cepat', (tester) async {
      final quick = FakeQuickFoodRepository();
      await pumpHomeApp(
        tester,
        repository: FakeConsumptionRepository(items: _frequentBakso()),
        quickFoods: quick,
      );

      expect(find.textContaining('sudah 3× dicatat'), findsOneWidget);
      await scrollTo(tester, 'quickSuggestionAccept');
      await tester.tap(find.byKey(const Key('quickSuggestionAccept')));
      await tester.pumpAndSettle();

      expect(quick.foods.keys, ['bakso']);
      expect(find.byKey(const Key('quickSuggestion')), findsNothing);
      expect(find.text('Bakso disimpan ke Catat Cepat.'), findsOneWidget);
    });

    testWidgets('saran: Nanti saja menyembunyikan saran untuk makanan itu', (tester) async {
      final quick = FakeQuickFoodRepository();
      await pumpHomeApp(
        tester,
        repository: FakeConsumptionRepository(items: _frequentBakso()),
        quickFoods: quick,
      );

      await scrollTo(tester, 'quickSuggestionDismiss');
      await tester.tap(find.byKey(const Key('quickSuggestionDismiss')));
      await tester.pumpAndSettle();

      expect(quick.dismissed, {'bakso'});
      expect(quick.foods, isEmpty);
      expect(find.byKey(const Key('quickSuggestion')), findsNothing);
    });

    testWidgets('Lihat semua: cari, catat, lalu hapus dari daftar dan urungkan', (tester) async {
      final repository = FakeConsumptionRepository();
      final quick = FakeQuickFoodRepository(foods: [indomieQuickFood(), quickFood('Roti Tawar', sodiumMg: 260)]);
      await pumpHomeApp(tester, repository: repository, quickFoods: quick);

      await scrollTo(tester, 'quickFoodsSeeAll');
      await tester.tap(find.byKey(const Key('quickFoodsSeeAll')));
      await tester.pumpAndSettle();
      expect(find.text('Roti Tawar'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('quickFoodsSearch')), 'indo');
      await tester.pump();
      expect(find.text('Roti Tawar'), findsNothing);

      await tester.tap(find.byKey(const Key('quickFoodLog-Indomie Mi Goreng')));
      await tester.pumpAndSettle();
      expect(repository.items.single.productName, 'Indomie Mi Goreng');
      expect(find.text('Indomie Mi Goreng dicatat lagi (750 mg).'), findsOneWidget);

      await tester.tap(find.byKey(const Key('quickFoodRemove-Indomie Mi Goreng')));
      await tester.pumpAndSettle();
      expect(quick.foods.keys, ['roti tawar']);
      expect(find.text('Indomie Mi Goreng dihapus dari Catat Cepat.'), findsOneWidget);

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(quick.foods.keys, containsAll(['roti tawar', 'indomie mi goreng']));
    });
  });
}
