import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/videos/phone_videos.dart';
import 'package:engine/src/videos/video_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

class _Phone extends PhoneApi {
  int settingsOpened = 0;

  @override
  Future<DeviceInfo> deviceInfo() async =>
      DeviceInfo(model: 'Test phone', systemVersion: 'Android 16 (API 36)');

  @override
  Future<void> openSystemSettings() async => settingsOpened++;

  bool granted = false;

  PermissionFacts get _facts => PermissionFacts(
    all: granted,
    selected: false,
    asked: granted,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<PermissionFacts> permissionFacts() async => _facts;

  @override
  Future<PermissionFacts> requestPermission() async {
    granted = true;
    return _facts;
  }

  @override
  Future<Uint8List?> thumbnail(int id, int size) async =>
      id == 7 ? Uint8List(size) : null;
}

class _Videos extends VideoPhoneApi {
  @override
  Future<Uint8List?> thumbnail(int id, int size) async =>
      id == 9 ? Uint8List(size * 2) : null;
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

  test('asks for access and gives the new answer', () async {
    final engine = RealEngine(phone: _Phone());
    expect(await engine.access(), PhotoAccess.notAsked);
    expect(await engine.requestAccess(), PhotoAccess.full);
    expect(await engine.access(), PhotoAccess.full);
  });

  test('a thumbnail, or null for an image that is not there', () async {
    final engine = RealEngine(
      phone: _Phone(),
      videos: AndroidVideos(_Videos()),
    );
    expect(await engine.thumbnail('7', size: 64), hasLength(64));
    expect(await engine.thumbnail('8'), isNull);
    expect(await engine.thumbnail('9', size: 64), hasLength(128));
    expect(await engine.thumbnail('not a number'), isNull);
  });
}
