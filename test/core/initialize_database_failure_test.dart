import 'package:fl_network_inspector/fl_network_inspector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(NetworkInspector.resetForTesting);

  // Headless tests register no sqflite factory, so opening the database throws.
  test('initialize falls back to in-memory storage when the database fails',
      () async {
    await NetworkInspector.initialize(
      config: const NetworkInspectorConfig(
        enabled: true,
        enableShakeDetection: false,
      ),
    );

    expect(
      NetworkInspector.repository,
      isA<InMemoryNetworkInspectorRepository>(),
    );

    await NetworkInspector.logApi(
      method: 'GET',
      url: 'https://api.example.com/health',
      statusCode: 200,
    );

    expect(await NetworkInspector.repository!.getRecordCount(), 1);
  });
}
