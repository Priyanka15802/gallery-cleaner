import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/photo_access.dart';
import 'package:engine/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PhotoAccess answer({
    bool all = false,
    bool selected = false,
    bool asked = true,
    bool refused = false,
    bool? wouldExplain = false,
  }) => photoAccessFrom(
    PermissionFacts(
      all: all,
      selected: selected,
      asked: asked,
      refused: refused,
      wouldExplain: wouldExplain,
    ),
  );

  test('a new app has not asked', () {
    expect(answer(asked: false), PhotoAccess.notAsked);
  });

  test('every photo, also when "selected" is granted along with it', () {
    expect(answer(all: true), PhotoAccess.full);
    expect(answer(all: true, selected: true), PhotoAccess.full);
  });

  test('selected photos only, even after an earlier refusal', () {
    expect(answer(selected: true), PhotoAccess.selectedOnly);
    expect(answer(selected: true, refused: true), PhotoAccess.selectedOnly);
  });

  test('refused once: the system will ask again', () {
    expect(answer(refused: true, wouldExplain: true), PhotoAccess.denied);
  });

  test('refused twice: only system settings can help', () {
    expect(answer(refused: true), PhotoAccess.blocked);
  });

  test('closing the question is not a refusal', () {
    expect(answer(), PhotoAccess.denied);
  });

  test('without a screen we do not claim to be blocked', () {
    expect(answer(refused: true, wouldExplain: null), PhotoAccess.denied);
  });
}
