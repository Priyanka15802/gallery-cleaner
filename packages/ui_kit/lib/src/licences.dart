import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the font's licence to the app's licence page. Call once at start.
void addKitLicences() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Anek',
    ], await rootBundle.loadString('packages/ui_kit/licences/anek_ofl.txt'));
  });
}
