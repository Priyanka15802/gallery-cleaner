import 'dart:io';

/// What Google Play judges an app by from 15 February 2027: memory that no
/// file stands behind, in use or swapped out. In bytes, from the text of
/// `/proc/self/status`. Null where the phone does not say.
int? countedByGoogle(String status) {
  final inUse = _kilobytes(status, 'RssAnon');
  final swapped = _kilobytes(status, 'VmSwap');
  return inUse == null || swapped == null ? null : (inUse + swapped) * 1024;
}

/// How much Google allows an app on a phone with this much memory, in bytes,
/// from the text of `/proc/meminfo`. Null where Google sets no limit.
/// https://support.google.com/googleplay/android-developer/answer/18852573
({int open, int behind})? allowedByGoogle(String meminfo) {
  final all = _kilobytes(meminfo, 'MemTotal');
  if (all == null) return null;
  return switch (all ~/ 1024) {
    < 3200 => null,
    < 4800 => (open: 2000000000, behind: 1000000000),
    < 6800 => (open: 2250000000, behind: 1250000000),
    < 9216 => (open: 2250000000, behind: 1500000000),
    < 14336 => (open: 3250000000, behind: 1750000000),
    < 18432 => (open: 4250000000, behind: 2000000000),
    _ => null,
  };
}

int? _kilobytes(String text, String name) {
  final match = RegExp(
    '^$name:\\s+(\\d+) kB',
    multiLine: true,
  ).firstMatch(text);
  return match == null ? null : int.parse(match.group(1)!);
}

int? readCountedByGoogle() => _read('/proc/self/status', countedByGoogle);

({int open, int behind})? readAllowedByGoogle() =>
    _read('/proc/meminfo', allowedByGoogle);

T? _read<T>(String path, T? Function(String) parse) {
  try {
    return parse(File(path).readAsStringSync());
  } on FileSystemException {
    return null;
  }
}
