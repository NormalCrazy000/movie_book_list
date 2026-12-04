import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Runs tool/check_release_tag.sh against a throwaway git repository with one
// commit on main and one on another branch.
void main() {
  final script = File('tool/check_release_tag.sh').absolute.path;
  late Directory repo;
  late String onMain;
  late String offMain;

  // A clean environment: a git hook running these tests exports GIT_DIR and
  // friends, which would point git at the project instead of the temp repo.
  final env = {
    for (final e in Platform.environment.entries)
      if (!e.key.startsWith('GIT_')) e.key: e.value,
  };

  Future<String> git(List<String> args) async {
    final r = await Process.run(
      'git',
      ['-c', 'user.name=t', '-c', 'user.email=t@example.com', ...args],
      workingDirectory: repo.path,
      environment: env,
      includeParentEnvironment: false,
    );
    if (r.exitCode != 0) fail('git $args failed: ${r.stderr}');
    return (r.stdout as String).trim();
  }

  setUpAll(() async {
    repo = await Directory.systemTemp.createTemp('release_tag_test');
    await git(['init', '-q', '-b', 'main']);
    await git(['commit', '-q', '--allow-empty', '-m', 'first']);
    onMain = await git(['rev-parse', 'HEAD']);
    await git(['checkout', '-q', '-b', 'side']);
    await git(['commit', '-q', '--allow-empty', '-m', 'side only']);
    offMain = await git(['rev-parse', 'HEAD']);
  });

  tearDownAll(() => repo.delete(recursive: true));

  Future<ProcessResult> check(String tag, String sha) => Process.run(
    'bash',
    [script, tag, sha, 'main'],
    workingDirectory: repo.path,
    environment: env,
    includeParentEnvironment: false,
  );

  test('valid tag on main prints the version', () async {
    final r = await check('v0.1.0', onMain);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect((r.stdout as String).trim(), '0.1.0');
  });

  test('multi-digit parts are fine', () async {
    final r = await check('v10.20.300', onMain);
    expect((r.exitCode, (r.stdout as String).trim()), (0, '10.20.300'));
  });

  for (final tag in ['v1.2', 'v1.2.3-beta', 'release-1', '1.2.3', 'v1.2.x']) {
    test('rejects tag $tag', () async {
      final r = await check(tag, onMain);
      expect(r.exitCode, 1);
      expect(r.stderr, contains('vX.Y.Z'));
    });
  }

  test('rejects a commit that is not on main', () async {
    final r = await check('v0.1.0', offMain);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('not on main'));
  });
}
