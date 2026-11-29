// Coverage gate 6 (docs/architecture.md §8): line coverage of lib/domain and
// lib/application must be >= the threshold. Generated files are excluded.
// Usage: flutter test --coverage && dart run tool/check_coverage.dart [lcov]
import 'dart:io';

const threshold = 80.0;
const measured = ['lib/domain/', 'lib/application/'];

void main(List<String> args) {
  final lcov = File(args.isEmpty ? 'coverage/lcov.info' : args.first);
  if (!lcov.existsSync()) {
    stderr.writeln('${lcov.path} not found: run flutter test --coverage');
    exit(2);
  }
  var found = 0;
  var hit = 0;
  String? current;
  for (final line in lcov.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3);
      current = measured.any(path.contains) && !path.endsWith('.g.dart')
          ? path
          : null;
    } else if (current != null && line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (current != null && line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }
  if (found == 0) {
    stdout.writeln('Coverage: no measurable lines in ${measured.join(', ')}');
    return;
  }
  final pct = hit * 100 / found;
  final summary =
      '${pct.toStringAsFixed(1)}% ($hit/$found lines) of '
      '${measured.join(' + ')}, threshold $threshold%';
  if (pct < threshold) {
    stderr.writeln('FAIL: coverage $summary');
    exit(1);
  }
  stdout.writeln('OK: coverage $summary');
}
