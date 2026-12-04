import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sodiscan/core/logging/app_log.dart';
import 'package:sodiscan/core/logging/log_entry.dart';
import 'package:sodiscan/core/logging/log_redaction.dart';
import 'package:sodiscan/core/logging/log_store.dart';
import 'package:sodiscan/data/services/logging_http_client.dart';
import 'package:sodiscan/domain/entities/food_consumption.dart';
import 'package:sodiscan/domain/entities/sync_report.dart';
import 'package:sodiscan/domain/usecases/get_product_by_barcode.dart';
import 'package:sodiscan/domain/usecases/record_consumption.dart';
import 'package:sodiscan/domain/usecases/sync_consumptions.dart';
import 'package:sodiscan/presentation/providers/product_lookup_notifier.dart';
import 'package:sodiscan/presentation/providers/server_sync_notifier.dart';

import '../helpers/fake_consumption_repository.dart';
import '../helpers/fake_consumption_sync_repository.dart';
import '../helpers/fake_product_repository.dart';

const _barcode = '089686010947';

FoodConsumption _item(String id, String name) => FoodConsumption(
  id: id,
  productName: name,
  sodiumMg: 500,
  source: ConsumptionSource.manual,
  consumedAt: fixedNow,
);

void main() {
  late InMemoryLogStore store;
  final printed = <String>[];

  setUp(() {
    store = InMemoryLogStore();
    printed.clear();
    AppLog.configure(store: store, minLevel: LogLevel.debug, printer: printed.add);
  });

  tearDown(AppLog.reset);

  String allLogs() => store.readAll().map((entry) => entry.format(withStackTrace: true)).join('\n');

  group('Aturan penyamaran', () {
    test('maskBarcode hanya menyisakan 4 digit terakhir dan panjangnya tetap', () {
      expect(maskBarcode(_barcode), '********0947');
      expect(maskBarcode(' 12345678 '), '****5678');
      expect(maskBarcode('123'), '***');
    });

    test('redactUrl membuang query, user info, dan menyamarkan barcode/ID di path', () {
      final offUrl = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$_barcode.json?fields=product_name');
      expect(redactUrl(offUrl), 'https://world.openfoodfacts.org/api/v2/product/<barcode>.json');

      final serverUrl = Uri.parse('http://user:pw@192.168.1.10:8080/api/consumptions/1732500000000000');
      expect(redactUrl(serverUrl), 'http://192.168.1.10:8080/api/consumptions/<id>');

      expect(redactUrl(Uri.parse('http://10.0.2.2:8080')), 'http://10.0.2.2:8080');
    });

    test('redactText menyamarkan URL di dalam pesan exception', () {
      final text = redactText('ClientException: Failed host lookup, uri=https://world.openfoodfacts.org/api/v2/product/$_barcode.json');
      expect(text, isNot(contains(_barcode)));
      expect(text, contains('product/<barcode>.json'));
    });
  });

  group('AppLog', () {
    test('URL di pesan dan error disamarkan sebelum disimpan dan dicetak', () {
      AppLog.w('Test', 'GET https://x.org/product/$_barcode.json gagal', 'SocketException uri=https://x.org/product/$_barcode.json');

      expect(allLogs(), isNot(contains(_barcode)));
      expect(printed.join('\n'), isNot(contains(_barcode)));
    });

    test('build release tidak mencetak log ke konsol (logcat), debug tetap mencetak', () {
      expect(defaultLogPrinter(release: true), isNot(same(debugPrint)));
      expect(defaultLogPrinter(release: false), same(debugPrint));

      final releasePrinter = defaultLogPrinter(release: true);
      AppLog.configure(printer: releasePrinter);
      AppLog.i('Test', 'hanya di store');

      expect(store.readAll().single.message, 'hanya di store');
    });
  });

  group('Sumber log yang sebelumnya bocor', () {
    test('L1: pencarian barcode hanya mencatat barcode tersamar', () async {
      final notifier = ProductLookupNotifier(
        getProductByBarcode: GetProductByBarcode(FakeProductRepository(product: indomieProduct)),
        recordConsumption: RecordConsumption(FakeConsumptionRepository(), clock: () => fixedNow),
      );

      await notifier.search(_barcode);

      expect(allLogs(), contains('********0947'));
      expect(allLogs(), isNot(contains(_barcode)));
    });

    test('L1: pencarian gagal juga tidak membocorkan barcode', () async {
      final repository = FakeProductRepository()..failLookup = true;
      final notifier = ProductLookupNotifier(
        getProductByBarcode: GetProductByBarcode(repository),
        recordConsumption: RecordConsumption(FakeConsumptionRepository(), clock: () => fixedNow),
      );

      await notifier.search(_barcode);

      expect(allLogs(), contains('gagal'));
      expect(allLogs(), isNot(contains(_barcode)));
    });

    test('L2 dan L4: LoggingHttpClient tidak mencatat barcode, ID, atau query', () async {
      final client = LoggingHttpClient(MockClient((_) async => http.Response('{}', 200)));

      await client.get(Uri.parse('https://world.openfoodfacts.org/api/v2/product/$_barcode.json?fields=nutriments'));
      await client.put(Uri.parse('http://192.168.1.10:8080/api/consumptions/1732500000000000'), body: '{}');

      expect(allLogs(), isNot(contains(_barcode)));
      expect(allLogs(), isNot(contains('1732500000000000')));
      expect(allLogs(), isNot(contains('fields=')));
      expect(allLogs(), contains('GET https://world.openfoodfacts.org/api/v2/product/<barcode>.json -> 200'));
    });

    test('L2: error koneksi yang memuat URL juga disamarkan', () async {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$_barcode.json');
      final client = LoggingHttpClient(MockClient((_) async => throw http.ClientException('offline', url)));

      await expectLater(client.get(url), throwsA(isA<http.ClientException>()));

      expect(allLogs(), isNot(contains(_barcode)));
    });

    test('L3: upload sebagian gagal tidak mencatat nama makanan', () async {
      final local = FakeConsumptionRepository(items: [_item('a', 'Indomie Goreng'), _item('b', 'Sosis Rahasia')]);
      final remote = FakeConsumptionSyncRepository()..failIds = {'b'};
      final notifier = ServerSyncNotifier(
        getServerConsumptions: GetServerConsumptions(remote),
        uploadConsumptions: UploadConsumptions(local, remote),
        restoreConsumptions: RestoreConsumptions(remote, local),
      );

      final message = await notifier.upload();

      expect(message, contains('Sosis Rahasia'), reason: 'pesan di layar tetap menyebut makanan yang gagal');
      expect(allLogs(), isNot(contains('Sosis Rahasia')));
      expect(allLogs(), isNot(contains('Indomie Goreng')));
      expect(allLogs(), contains('upload: 1/2 terkirim, 1 gagal'));
    });

    test('ringkasan log sinkronisasi hanya berisi angka', () {
      expect(
        ServerSyncNotifier.restoreLogSummary(const RestoreReport(added: 2, updated: 1, keptLocal: 1)),
        'restore: 2 baru, 1 diperbarui, 1 lokal dipertahankan, 0 dilewati',
      );
    });
  });

  test('backup Android dimatikan dan file Hive dikecualikan dari transfer data', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));

    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml').readAsStringSync();
    expect(RegExp(r'<exclude domain="root" />').allMatches(rules).length, 2);
  });
}
