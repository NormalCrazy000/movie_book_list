// Docs gate 14d (ADR 0001): every documentation page exists in English
// (`name.md`) and Italian (`name.it.md`), and each links to the other.
// Usage: dart run tool/check_docs_i18n.dart
import 'dart:io';

/// English-only files (ADR 0001).
const englishOnly = {'AGENTS.md', 'CLAUDE.md', 'CHANGELOG.md'};

void main() {
  final pages = <String>[
    for (final f in Directory('docs').listSync(recursive: true))
      if (f is File && f.path.endsWith('.md')) f.path,
    for (final f in Directory('.').listSync())
      if (f is File && f.path.endsWith('.md')) f.path.substring(2),
  ]..removeWhere(englishOnly.contains);

  final failures = <String>[];
  for (final page in pages) {
    final isIt = page.endsWith('.it.md');
    final twin = isIt
        ? page.replaceFirst(RegExp(r'\.it\.md$'), '.md')
        : page.replaceFirst(RegExp(r'\.md$'), '.it.md');
    if (!File(twin).existsSync()) {
      failures.add('$page has no ${isIt ? 'English' : 'Italian'} twin $twin');
      continue;
    }
    final twinName = twin.split('/').last;
    if (!File(page).readAsStringSync().contains('($twinName)')) {
      failures.add('$page does not link to $twinName (language switch)');
    }
  }
  if (failures.isNotEmpty) {
    stderr.writeln('FAIL:');
    for (final f in failures) {
      stderr.writeln('  $f');
    }
    exit(1);
  }
  stdout.writeln('OK: ${pages.length} pages, all with their translation');
}
