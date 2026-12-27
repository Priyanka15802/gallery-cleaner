import 'package:engine_lab/app_memory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only what no file stands behind, in use or swapped out', () {
    expect(
      countedByGoogle('''
VmRSS:	  400000 kB
RssAnon:	  200000 kB
RssFile:	  190000 kB
RssShmem:	   10000 kB
VmSwap:	   50000 kB
'''),
      250000 * 1024,
    );
    expect(countedByGoogle('VmRSS:	  400000 kB'), isNull);
    expect(countedByGoogle(''), isNull);
  });

  test('the limit goes by the memory that the phone says it has', () {
    String phone(int megabytes) => 'MemTotal:       ${megabytes * 1024} kB\n';
    expect(allowedByGoogle(phone(3199)), isNull);
    expect(allowedByGoogle(phone(3200)), (
      open: 2000000000,
      behind: 1000000000,
    ));
    expect(allowedByGoogle(phone(4800))?.behind, 1250000000);
    expect(allowedByGoogle(phone(7600))?.behind, 1500000000);
    expect(allowedByGoogle(phone(11500))?.open, 3250000000);
    expect(allowedByGoogle(phone(15500))?.open, 4250000000);
    expect(allowedByGoogle(phone(18432)), isNull);
    expect(allowedByGoogle(''), isNull);
  });
}
