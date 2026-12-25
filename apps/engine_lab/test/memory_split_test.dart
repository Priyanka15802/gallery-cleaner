import 'package:engine_lab/memory_split.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adds up each kind, the largest first', () {
    final split = splitMemory('''
12c00000-32c00000 rw-p 00000000 00:00 0    [anon:dalvik-main space (region space)]
Size:             524288 kB
Rss:                4000 kB
Pss:                3000 kB
Pss_Dirty:          2500 kB
VmFlags: rd wr mr mw me ac
7a00000000-7a00040000 rw-p 00000000 00:00 0    [anon:scudo:primary]
Pss:                 500 kB
7a00040000-7a00080000 rw-p 00000000 00:00 0    [anon:scudo:secondary]
Pss:               90000 kB
7b00000000-7b00040000 r-xp 00001000 fe:01 4711    /data/app/lib/arm64/libflutter.so
Pss:                7000 kB
7c00000000-7c00040000 rw-p 00000000 00:00 0    [anon:dart-heap]
Pss:                2000 kB
7d00000000-7d00040000 rw-s 00000000 00:01 12    /dev/mali0
Pss:                1000 kB
7e00000000-7e00040000 rw-p 00000000 00:00 0 
Pss:                  40 kB
7f00000000-7f00040000 ---p 00000000 00:00 0    [stack]
Pss:                   0 kB
''');
    expect(split, <String, int>{
      'native': 90500 * 1024,
      'code and files': 7000 * 1024,
      'Java': 3000 * 1024,
      'Dart': 2000 * 1024,
      'graphics': 1000 * 1024,
      'other': 40 * 1024,
    });
    expect(split.keys.first, 'native');
  });

  test('says nothing where the phone says nothing', () {
    expect(splitMemory(''), isEmpty);
  });
}
