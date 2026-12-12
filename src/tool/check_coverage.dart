import 'dart:io';

/// Fails when line coverage drops below a minimum.
///
/// Usage (after `flutter test --coverage`):
///
/// ```sh
/// dart run tool/check_coverage.dart <min percent> [coverage/lcov.info]
/// ```
///
/// Generated code (`*.g.dart`, `l10n/generated/`) is left out - it is not
/// written by hand, so it should not move the number.
void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/check_coverage.dart <min> [lcov]');
    exit(64);
  }
  final minimum = double.parse(args[0]);
  final file = File(args.length > 1 ? args[1] : 'coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln('${file.path} not found - run flutter test --coverage');
    exit(66);
  }

  var found = 0;
  var hit = 0;
  var skip = false;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3);
      skip = path.endsWith('.g.dart') || path.contains('l10n/generated/');
    } else if (!skip && line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (!skip && line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }

  final percent = found == 0 ? 0.0 : hit * 100 / found;
  stdout.writeln(
    'Line coverage: ${percent.toStringAsFixed(1)}% ($hit/$found lines), '
    'minimum ${minimum.toStringAsFixed(1)}%',
  );
  if (percent < minimum) {
    stderr.writeln('Coverage is below the minimum.');
    exit(1);
  }
}
