// Licence gate 8b (docs/architecture.md §9): every hosted package in
// pubspec.lock (runtime, dev and transitive) must have an allowed licence.
// The licence is the one pub.dev detected (score API tags `license:<spdx>`).
// Only public package names are sent to pub.dev, never project code.
// Usage: dart run tool/check_licenses.dart
import 'dart:convert';
import 'dart:io';

/// Allowed SPDX ids (ADR 0003, docs/dependencies.md).
const allowed = {
  'mit', 'bsd-2-clause', 'bsd-3-clause', 'apache-2.0', 'zlib', 'isc', //
};

/// Packages approved by the owner despite their licence: name -> reason.
const exceptions = <String, String>{};

Future<void> main() async {
  final lock = jsonDecode(
    File('pubspec.lock').readAsStringSync(),
  ) as Map<String, Object?>;
  final packages =
      (lock['packages']! as Map<String, Object?>).entries
          .where(
            (e) => (e.value! as Map<String, Object?>)['source'] == 'hosted',
          )
          .map((e) => e.key)
          .toList()
        ..sort();

  final client = HttpClient();
  final failures = <String>[];
  try {
    for (final name in packages) {
      final req = await client.getUrl(
        Uri.https('pub.dev', '/api/packages/$name/score'),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        failures.add('$name: pub.dev answered ${res.statusCode}');
        continue;
      }
      final tags =
          ((jsonDecode(body) as Map<String, Object?>)['tags']! as List<Object?>)
              .cast<String>()
              .where((t) => t.startsWith('license:'))
              .map((t) => t.substring('license:'.length))
              .where((t) => !{'fsf-libre', 'osi-approved'}.contains(t))
              .toSet();
      final ok = tags.isNotEmpty && tags.every(allowed.contains);
      if (ok) {
        stdout.writeln('  ok  $name: ${tags.join(', ')}');
      } else if (exceptions.containsKey(name)) {
        stdout.writeln('  ok  $name: ${tags.join(', ')} (${exceptions[name]})');
      } else {
        failures.add('$name: ${tags.isEmpty ? 'unknown' : tags.join(', ')}');
      }
    }
  } finally {
    client.close();
  }
  if (failures.isNotEmpty) {
    stderr.writeln('FAIL: licences not in the allowlist:');
    for (final f in failures) {
      stderr.writeln('  $f');
    }
    exit(1);
  }
  stdout.writeln('OK: ${packages.length} packages, all licences allowed');
}
