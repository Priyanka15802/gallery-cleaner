/// What holds the memory, in bytes, from the text of `/proc/self/smaps`. It
/// says which kind, never which image.
Map<String, int> splitMemory(String smaps) {
  final split = <String, int>{};
  var kind = '';
  for (final line in smaps.split('\n')) {
    if (_area.firstMatch(line) case final match?) {
      kind = _kindOf(match.group(1)!);
    } else if (_share.firstMatch(line) case final match?) {
      final bytes = int.parse(match.group(1)!) * 1024;
      split.update(kind, (sum) => sum + bytes, ifAbsent: () => bytes);
    }
  }
  return Map.fromEntries(
    split.entries.where((entry) => entry.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value)),
  );
}

// "7f1c000-7f1d000 rw-p 00000000 00:00 0    [anon:scudo:primary]"
final RegExp _area = RegExp(
  r'^[0-9a-f]+-[0-9a-f]+ \S{4} [0-9a-f]+ \S+ \d+ *(.*)$',
);
final RegExp _share = RegExp(r'^Pss: +(\d+) kB');

String _kindOf(String name) {
  if (name.contains('dalvik')) return 'Java';
  // Android's own allocators. ML Kit, the models and open images are here.
  if (RegExp('scudo|malloc|GWP-ASan').hasMatch(name)) return 'native';
  if (RegExp('kgsl|mali|dmabuf|gralloc|/dev/dri').hasMatch(name)) {
    return 'graphics';
  }
  if (name.startsWith('/')) return 'code and files';
  // The phone gives most of Dart's memory no name.
  return 'Dart and the rest';
}
