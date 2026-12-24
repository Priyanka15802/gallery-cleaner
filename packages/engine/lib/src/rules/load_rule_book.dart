import 'package:flutter/services.dart';

import 'rule_book.dart';

/// Reads the rule book that is built into the app. Load it once: parsing takes
/// a moment. A background isolate cannot read assets by itself, so give it the
/// finished [RuleBook] or the three texts.
Future<RuleBook> loadRuleBook([AssetBundle? bundle]) async {
  final from = bundle ?? rootBundle;
  Future<String> read(String name) =>
      from.loadString('packages/engine/assets/rules/$name.csv', cache: false);
  return RuleBook.parse(
    words: await read('words'),
    festivals: await read('festivals'),
    festivalDates: await read('festival_dates'),
  );
}
