import 'package:contracts/contracts.dart';

/// Works out where an image came from. [folder] is relative to the storage it
/// is on, such as `Pictures/Screenshots/`.
///
/// An app's own folder is the surest sign. Next comes the name WhatsApp gives
/// its files, which survives a move to another folder or a new phone.
MediaSource mediaSourceOf({required String folder, required String name}) {
  final parts = folder
      .toLowerCase()
      .split('/')
      .where((part) => part.isNotEmpty)
      .toList();

  for (final part in parts) {
    final app = _appFolders[part];
    if (app != null) return app;
    if (_telegramPackage.hasMatch(part)) return MediaSource.telegram;
  }
  if (_whatsappName.hasMatch(name)) return MediaSource.whatsapp;
  if (parts.any(_screenshotFolders.contains) ||
      _screenshotName.hasMatch(name)) {
    return MediaSource.screenshot;
  }
  if (_isCameraFolder(parts)) return MediaSource.camera;
  if (parts.any(_downloadFolders.contains)) return MediaSource.download;
  return MediaSource.other;
}

const Map<String, MediaSource> _appFolders = <String, MediaSource>{
  'com.whatsapp.w4b': MediaSource.whatsappBusiness,
  'whatsapp business': MediaSource.whatsappBusiness,
  'whatsapp business images': MediaSource.whatsappBusiness,
  'whatsapp business video': MediaSource.whatsappBusiness,
  'whatsapp business animated gifs': MediaSource.whatsappBusiness,
  'whatsapp business documents': MediaSource.whatsappBusiness,
  'com.whatsapp': MediaSource.whatsapp,
  'whatsapp': MediaSource.whatsapp,
  'whatsapp images': MediaSource.whatsapp,
  'whatsapp video': MediaSource.whatsapp,
  'whatsapp animated gifs': MediaSource.whatsapp,
  'whatsapp documents': MediaSource.whatsapp,
  'telegram': MediaSource.telegram,
  'telegram images': MediaSource.telegram,
  'telegram video': MediaSource.telegram,
  'telegram documents': MediaSource.telegram,
  'telegram x': MediaSource.telegram,
  'com.instagram.android': MediaSource.instagram,
  'instagram': MediaSource.instagram,
};

/// The Play version, the one from Telegram's website, and Telegram X.
final RegExp _telegramPackage = RegExp(
  r'^org\.(telegram\.messenger(\.\w+)?|thunderdog\.challegram)$',
);

/// `IMG-20261223-WA0001.jpg` from the phone app, also with an ending such as
/// `(1)`, and `WhatsApp Image 2026-12-23 at 10.15.30.jpeg` from the computer.
final RegExp _whatsappName = RegExp(
  r'^((IMG|VID|STK)-\d{8}-WA\d{4}|WhatsApp (Image|Video) \d{4}-\d{2}-\d{2} at )',
  caseSensitive: false,
);

const Set<String> _screenshotFolders = <String>{'screenshots', 'screenshot'};

final RegExp _screenshotName = RegExp(
  r'^screen[ _-]?shot[ _-]?\d',
  caseSensitive: false,
);

/// Cameras write to `DCIM/Camera`, to numbered folders such as
/// `DCIM/100ANDRO`, or straight into `DCIM`. Other apps make their own folder
/// there, so the rest of `DCIM` proves nothing.
bool _isCameraFolder(List<String> parts) {
  final dcim = parts.indexOf('dcim');
  if (dcim < 0) return false;
  if (dcim == parts.length - 1) return true;
  final next = parts[dcim + 1];
  return next == 'camera' ||
      next == 'opencamera' ||
      RegExp(r'^\d{3}[a-z0-9_]{5}$').hasMatch(next);
}

const Set<String> _downloadFolders = <String>{'download', 'downloads'};
