// Merender screenshot layar utama SodiScan dengan data & ukuran layar yang sama,
// untuk dokumentasi perbandingan UI (lihat docs/screenshots/ui-redesign/README.md).
//
// Dilewati saat `flutter test` biasa. Untuk merender, pilih nama folder tujuan:
//   $env:UI_SHOTS = 'after'; flutter test test/screenshots --update-goldens
// Hasil tersimpan di docs/screenshots/ui-redesign/<UI_SHOTS>/.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sodiscan/core/theme/app_theme.dart';
import 'package:sodiscan/domain/entities/food_consumption.dart';
import 'package:sodiscan/domain/repositories/settings_repository.dart';
import 'package:sodiscan/domain/services/device_authenticator.dart';
import 'package:sodiscan/domain/services/notification_service.dart';
import 'package:sodiscan/domain/usecases/get_product_by_barcode.dart';
import 'package:sodiscan/domain/usecases/record_consumption.dart';
import 'package:sodiscan/presentation/providers/app_lock_notifier.dart';
import 'package:sodiscan/presentation/providers/product_lookup_notifier.dart';
import 'package:sodiscan/presentation/screens/lock/app_lock_gate.dart';
import 'package:sodiscan/presentation/screens/product_lookup/product_lookup_screen.dart';
import 'package:sodiscan/presentation/screens/settings/settings_screen.dart';

import '../helpers/fake_consumption_repository.dart';
import '../helpers/fake_device_services.dart';
import '../helpers/fake_product_repository.dart';
import '../helpers/pump_home_app.dart';

const double _ratio = 2;

Future<void> _loadFonts() async {
  // flutter_tester ada di <flutter>/bin/cache/artifacts/engine/<platform>/.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final candidates = ['$artifacts/material_fonts', r'C:\src\flutter\bin\cache\artifacts\material_fonts'];
  final dir = candidates.firstWhere((d) => Directory(d).existsSync());
  Future<ByteData> f(String n) async => ByteData.view(File('$dir/$n').readAsBytesSync().buffer);
  await (FontLoader('Roboto')
        ..addFont(f('roboto-regular.ttf'))
        ..addFont(f('roboto-medium.ttf'))
        ..addFont(f('roboto-bold.ttf'))
        ..addFont(f('roboto-black.ttf')))
      .load();
  await (FontLoader('MaterialIcons')..addFont(f('materialicons-regular.otf'))).load();
}

FoodConsumption _item(String id, String name, double mg, int hoursAgo) => FoodConsumption(
  id: id,
  productName: name,
  sodiumMg: mg,
  source: ConsumptionSource.manual,
  consumedAt: fixedNow.subtract(Duration(hours: hoursAgo)),
);

List<FoodConsumption> _safeDay() => [indomieConsumption(), _item('b', 'Keripik Kentang Original', 420, 1)];

final String? _folder = Platform.environment['UI_SHOTS'];

Future<void> _shot(String name) => expectLater(
  find.byType(MaterialApp).first,
  matchesGoldenFile('../../docs/screenshots/ui-redesign/$_folder/$name.png'),
);

void _shotTest(String description, WidgetTesterCallback body) =>
    testWidgets(description, body, skip: _folder == null || !autoUpdateGoldenFiles);

void main() {
  // Font hanya dimuat saat benar-benar merender. Saat `flutter test` biasa (termasuk di CI Linux)
  // semua test di file ini dilewati, jadi folder font tidak perlu ada.
  setUpAll(() async {
    if (_folder == null || !autoUpdateGoldenFiles) return;
    await _loadFonts();
  });

  _shotTest('01 beranda aman', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(items: _safeDay()),
      quickFoods: FakeQuickFoodRepository(foods: [indomieQuickFood(), quickFood('Keripik Kentang Original', sodiumMg: 420)]),
      pixelRatio: _ratio,
    );
    await _shot('01_home_safe');
  });

  _shotTest('02 beranda bahaya', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(items: [..._safeDay(), _item('c', 'Sosis Bakar', 980, 3)]),
      pixelRatio: _ratio,
    );
    await _shot('02_home_danger');
  });

  _shotTest('03 beranda kosong', (tester) async {
    await pumpHomeApp(tester, repository: FakeConsumptionRepository(), pixelRatio: _ratio);
    await _shot('03_home_empty');
  });

  _shotTest('04 riwayat', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(items: _safeDay()),
      pixelRatio: _ratio,
    );
    await tester.tap(find.byKey(const Key('openHistoryButton')));
    await tester.pumpAndSettle();
    await _shot('04_history');
  });

  _shotTest('05 input manual', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(items: _safeDay()),
      quickFoods: FakeQuickFoodRepository(),
      pixelRatio: _ratio,
    );
    await tester.tap(find.byKey(const Key('manualInputButton')));
    await tester.pumpAndSettle();
    await _shot('05_manual_entry');
  });

  _shotTest('06 info produk', (tester) async {
    useLogicalSize(tester, phonePortrait, pixelRatio: _ratio);
    final notifier = ProductLookupNotifier(
      getProductByBarcode: GetProductByBarcode(FakeProductRepository(product: indomieProduct)),
      recordConsumption: RecordConsumption(FakeConsumptionRepository(), clock: () => fixedNow),
    );
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        debugShowCheckedModeBanner: false,
        home: ChangeNotifierProvider.value(
          value: notifier,
          child: const ProductLookupScreen(initialBarcode: '089686010947'),
        ),
      ),
    );
    await notifier.search('089686010947');
    await tester.pumpAndSettle();
    await _shot('06_product_lookup_success');
  });

  _shotTest('07 pengaturan', (tester) async {
    useLogicalSize(tester, phonePortrait, pixelRatio: _ratio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SettingsRepository>.value(value: FakeSettingsRepository()),
          Provider<DeviceAuthenticator>.value(value: FakeDeviceAuthenticator()),
          Provider<NotificationService>.value(value: FakeNotificationService()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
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
    await _shot('07_settings');
  });

  _shotTest('08 layar kunci', (tester) async {
    useLogicalSize(tester, phonePortrait, pixelRatio: _ratio);
    final lock = AppLockNotifier(
      settingsRepository: FakeSettingsRepository(const AppSettings(appLockEnabled: true)),
      authenticator: FakeDeviceAuthenticator(result: DeviceAuthResult.cancelled),
    );
    addTearDown(lock.dispose);
    await lock.init();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: lock,
        child: MaterialApp(theme: buildAppTheme(), debugShowCheckedModeBanner: false, home: const LockScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await _shot('08_lock_screen');
  });

  _shotTest('11 halaman catat cepat', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(
        items: [
          ..._safeDay(),
          for (var day = 1; day <= 3; day++)
            FoodConsumption(
              id: 'bakso-$day',
              productName: 'Bakso Sapi Kuah',
              sodiumMg: 890,
              source: ConsumptionSource.manual,
              consumedAt: fixedNow.subtract(Duration(days: day)),
            ),
        ],
      ),
      quickFoods: FakeQuickFoodRepository(
        foods: [indomieQuickFood(), quickFood('Keripik Kentang Original', sodiumMg: 420)],
      ),
      pixelRatio: _ratio,
    );
    await tester.ensureVisible(find.byKey(const Key('quickFoodsSeeAll')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quickFoodsSeeAll')));
    await tester.pumpAndSettle();
    await _shot('11_quick_foods');
  });

  _shotTest('10 beranda teks besar', (tester) async {
    await pumpHomeApp(
      tester,
      repository: FakeConsumptionRepository(items: _safeDay()),
      textScale: 2,
      pixelRatio: _ratio,
    );
    await _shot('10_home_large_text');
  });
}
