import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../real_engine.dart';
import 'later_search_messages.g.dart';

/// The phone starts this without the app's screens to finish a search that the
/// person has started: while it charges, or when the app was closed while the
/// search went on behind other apps. `ClosedSearch.kt` and
/// `ClosedSearch.swift` know it by its name and by this file's.
@pragma('vm:entry-point')
Future<void> finishSearch() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final engine = RealEngine(later: NothingLater());
  var state = SearchState.unfinished;
  try {
    // Before the first wait, so that a stop is never missed.
    final search = engine.finishSearch();
    ClosedSearchStopApi.setUp(_Stop(engine));
    if (defaultTargetPlatform == TargetPlatform.android) {
      engine.listenToStopButton();
    }
    state = await search;
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'engine',
        context: ErrorDescription('while finishing a search'),
      ),
    );
  } finally {
    await ClosedSearchApi().ended(state);
  }
}

final class _Stop implements ClosedSearchStopApi {
  _Stop(this._engine);

  final RealEngine _engine;

  @override
  void stop() => _engine.cancelScan();
}

/// For the search without the app: it has its turn already, and the phone
/// learns from [finishSearch] how it ended.
final class NothingLater extends LaterSearchApi {
  @override
  Future<void> takeTurn() async {}

  @override
  Future<void> searchIs(SearchState state) async {}
}
