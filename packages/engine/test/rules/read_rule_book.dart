import 'dart:io';

import 'package:engine/src/rules/rule_book.dart';

/// Reads the real data files from disk, without starting an app.
RuleBook readRuleBook() => RuleBook.parse(
  words: _asset('words'),
  festivals: _asset('festivals'),
  festivalDates: _asset('festival_dates'),
);

String _asset(String name) => File('assets/rules/$name.csv').readAsStringSync();
