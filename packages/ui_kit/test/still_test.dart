import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Future<bool> still(
    WidgetTester tester, {
    required bool less,
    bool? tired,
  }) async {
    late bool answer;
    final probe = Builder(
      builder: (context) {
        answer = KitStill.of(context);
        return const SizedBox();
      },
    );
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: less),
        child: tired == null ? probe : KitStill(tired: tired, child: probe),
      ),
    );
    return answer;
  }

  testWidgets('moves only when nothing asks for stillness', (tester) async {
    expect(await still(tester, less: false), isFalse);
    expect(await still(tester, less: false, tired: false), isFalse);
    expect(await still(tester, less: true), isTrue);
    expect(await still(tester, less: true, tired: false), isTrue);
    expect(await still(tester, less: false, tired: true), isTrue);
  });
}
