import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

class _Phone extends PhoneApi {
  int settingsOpened = 0;

  @override
  Future<DeviceInfo> deviceInfo() async =>
      DeviceInfo(model: 'Test phone', systemVersion: 'Android 16 (API 36)');

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}

void main() {
  test('describes the phone through the bridge', () async {
    final engine = RealEngine(phone: _Phone());
    expect(await engine.describePhone(), 'Test phone, Android 16 (API 36)');
  });

  test('opens the system settings through the bridge', () async {
    final phone = _Phone();
    await RealEngine(phone: phone).openSystemSettings();
    expect(phone.settingsOpened, 1);
  });

  test('calls that are not built say so instead of looking empty', () async {
    final EngineApi engine = RealEngine(phone: _Phone());
    final unbuilt = throwsA(isA<UnimplementedError>());
    await expectLater(engine.shelves(), unbuilt);
    await expectLater(engine.moveToBin(['1']), unbuilt);
    await expectLater(engine.scan().toList(), unbuilt);
  });
}
