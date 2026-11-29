// Architecture rules (docs/architecture.md §6), gate 5. No extra library:
// reads every import/export/part directive under lib/ and checks it against
// the module table. Also the forbidden-API part of the SAST gate (7).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _package = 'package:movie_book_list/';

/// Module of a file path relative to `lib/`, or null for generated l10n etc.
String _moduleOf(String libPath) {
  if (libPath == 'main.dart' || libPath.startsWith('app/')) return 'app';
  if (libPath.startsWith('adapters/')) return 'adapters';
  for (final m in ['domain', 'application', 'ui']) {
    if (libPath.startsWith('$m/')) return m;
  }
  return 'unknown';
}

/// Which modules of this package each module may import.
const _allowedModules = <String, Set<String>>{
  'domain': {'domain'},
  'application': {'domain', 'application'},
  'adapters': {'domain', 'application_ports', 'adapters'},
  'ui': {'domain', 'application', 'ui'},
  'app': {'domain', 'application', 'adapters', 'ui', 'app'},
};

/// External imports each module may use (prefix match). `dart:` libraries not
/// listed are forbidden.
const _allowedExternal = <String, List<String>>{
  'domain': ['dart:core', 'dart:async', 'dart:collection', 'dart:math'],
  'application': [
    'dart:core', 'dart:async', 'dart:collection', 'dart:math', //
  ],
  'adapters': [
    'dart:',
    'package:flutter/',
    'package:drift/',
    'package:sqlite3/',
    'package:path_provider/',
  ],
  'ui': [
    'dart:async',
    'dart:collection',
    'dart:math',
    'package:flutter/',
    'package:material_ui/',
    'package:intl/',
    'package:flutter_localizations/',
  ],
  'app': [
    'dart:async',
    'package:flutter/',
    'package:material_ui/',
    'package:flutter_localizations/',
  ],
};

/// Never allowed anywhere: data must not leave the device (§6).
const _forbiddenEverywhere = [
  'package:http/',
  'package:dio/',
  'package:web_socket_channel/',
  'package:grpc/',
  'package:firebase',
  'package:sentry',
];

/// Forbidden APIs in hand-written code (SAST, gate 7).
final _forbiddenApis = <RegExp, String>{
  RegExp(r'\bHttpClient\b'): 'network access (HttpClient)',
  RegExp(r'\b(Socket|RawSocket|WebSocket)\.connect\b'): 'network socket',
  RegExp(r'\bProcess\.(run|start)\b'): 'starting processes',
};

final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

bool _generated(String path) =>
    path.endsWith('.g.dart') || path.contains('/l10n/gen/');

List<String> violationsIn(Map<String, String> sources) {
  final violations = <String>[];
  for (final MapEntry(key: path, value: source) in sources.entries) {
    final module = _moduleOf(path);
    if (module == 'unknown') {
      violations.add('$path: file outside the known modules');
      continue;
    }
    for (final match in _directive.allMatches(source)) {
      final target = match.group(1)!;
      if (_forbiddenEverywhere.any(target.startsWith)) {
        violations.add('$path: network library "$target" is forbidden');
      } else if (target.startsWith(_package)) {
        final targetPath = target.substring(_package.length);
        var targetModule = _moduleOf(targetPath);
        if (targetPath.startsWith('application/ports/')) {
          targetModule = 'application_ports';
        }
        final allowed = _allowedModules[module]!;
        final ok =
            allowed.contains(targetModule) ||
            (targetModule == 'application_ports' &&
                allowed.contains('application'));
        if (!ok) violations.add('$path ($module) must not import $target');
      } else if (target.startsWith('dart:') || target.startsWith('package:')) {
        if (!_allowedExternal[module]!.any(target.startsWith)) {
          violations.add('$path ($module) must not import $target');
        }
      } else if (!(match.group(0)!.trimLeft().startsWith('part') &&
          _generated('${File(path).parent.path}/$target'))) {
        violations.add('$path: relative import "$target", use $_package');
      }
    }
    if (!_generated(path)) {
      for (final MapEntry(key: api, value: why) in _forbiddenApis.entries) {
        if (api.hasMatch(source)) violations.add('$path: forbidden API, $why');
      }
    }
  }
  return violations;
}

void main() {
  test('lib/ respects the module dependency rules', () {
    final sources = {
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart') && !_generated(f.path))
          f.path.substring('lib/'.length): f.readAsStringSync(),
    };
    expect(sources, isNotEmpty);
    expect(violationsIn(sources), isEmpty);
  });

  // The rule checker itself must catch violations, or it proves nothing.
  test('the checker catches a domain -> adapter import', () {
    expect(
      violationsIn({
        'domain/x.dart': "import 'package:movie_book_list/adapters/y.dart';",
      }),
      hasLength(1),
    );
  });

  test('the checker catches ui -> adapters, network and relative imports', () {
    expect(
      violationsIn({
        'ui/a.dart': "import 'package:movie_book_list/adapters/y.dart';",
        'ui/b.dart': "import 'package:http/http.dart';",
        'ui/c.dart': "import '../domain/z.dart';",
        'adapters/d.dart': 'final c = HttpClient();',
      }),
      hasLength(4),
    );
  });
}
