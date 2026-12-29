import 'package:app/src/state/phone_tired.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// C42: the moments that move stand still on a low battery or a warm phone,
/// and while the phone has not said.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('follows what the phone says, and says yes without an answer', () async {
    bool? phone;
    var asked = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PhoneTired.phone, (call) async {
          expect(call.method, 'read');
          asked++;
          if (phone == null) throw MissingPluginException();
          return phone;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PhoneTired.phone, null),
    );
    final tired = PhoneTired();
    expect(tired.tired, isTrue, reason: 'until the phone answers');
    phone = false;
    await tired.read();
    expect(tired.tired, isFalse);
    phone = true;
    await tired.read();
    expect(tired.tired, isTrue);
    phone = null;
    await tired.read();
    expect(tired.tired, isTrue, reason: 'a phone that cannot tell');
    expect(asked, 3);
    tired.dispose();
  });
}
