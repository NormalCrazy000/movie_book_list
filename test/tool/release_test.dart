import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Runs tool/release.sh against a throwaway git repository holding only a
// pubspec.yaml.
void main() {
  final script = File('tool/release.sh').absolute.path;

  // A clean environment: a git hook running these tests exports GIT_DIR and
  // friends, which would point git at the project instead of the temp repo.
  final env = {
    for (final e in Platform.environment.entries)
      if (!e.key.startsWith('GIT_')) e.key: e.value,
    'GIT_AUTHOR_NAME': 't',
    'GIT_AUTHOR_EMAIL': 't@example.com',
    'GIT_COMMITTER_NAME': 't',
    'GIT_COMMITTER_EMAIL': 't@example.com',
  };

  late Directory repo;

  Future<String> git(List<String> args) async {
    final r = await Process.run(
      'git',
      args,
      workingDirectory: repo.path,
      environment: env,
      includeParentEnvironment: false,
    );
    if (r.exitCode != 0) fail('git $args failed: ${r.stderr}');
    return (r.stdout as String).trim();
  }

  Future<void> makeRepo(String version) async {
    repo = await Directory.systemTemp.createTemp('release_test');
    addTearDown(() => repo.delete(recursive: true));
    File('${repo.path}/pubspec.yaml')
        .writeAsStringSync('name: x\nversion: $version\n');
    await git(['init', '-q', '-b', 'main']);
    await git(['add', '.']);
    await git(['commit', '-q', '-m', 'first']);
  }

  Future<ProcessResult> release({String sub = ''}) => Process.run(
    'bash',
    [script],
    workingDirectory: '${repo.path}$sub',
    environment: env,
    includeParentEnvironment: false,
  );

  String pubspec() => File('${repo.path}/pubspec.yaml').readAsStringSync();

  test('releases the snapshot and starts the next one', () async {
    await makeRepo('0.1.0-SNAPSHOT');
    final r = await release();
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(
      await git(['show', 'v0.1.0:pubspec.yaml']),
      contains('version: 0.1.0'),
    );
    expect(
      await git(['show', 'v0.1.0:pubspec.yaml']),
      isNot(contains('SNAPSHOT')),
    );
    expect(
      await git(['log', '-1', '--format=%s', 'v0.1.0']),
      'release: v0.1.0',
    );
    expect(pubspec(), contains('version: 0.1.1-SNAPSHOT\n'));
    expect(
      await git(['log', '-1', '--format=%s']),
      'chore: start 0.1.1-SNAPSHOT',
    );
    expect(
      await git(['rev-parse', 'HEAD~1']),
      await git(['rev-parse', 'v0.1.0']),
    );
    expect(await git(['status', '--porcelain']), '');
    expect(r.stdout, contains('git push --atomic origin main v0.1.0'));
  });

  test('multi-digit patch', () async {
    await makeRepo('0.1.9-SNAPSHOT');
    final r = await release();
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(await git(['tag']), 'v0.1.9');
    expect(pubspec(), contains('version: 0.1.10-SNAPSHOT\n'));
  });

  test('works from a subdirectory', () async {
    await makeRepo('1.2.3-SNAPSHOT');
    Directory('${repo.path}/sub').createSync();
    final r = await release(sub: '/sub');
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(await git(['tag']), 'v1.2.3');
  });

  Future<void> expectRefusal(Future<void> Function() arrange) async {
    await arrange();
    final head = await git(['rev-parse', 'HEAD']);
    final tags = await git(['tag']);
    final status = await git(['status', '--porcelain']);
    final before = pubspec();
    final r = await release();
    expect(r.exitCode, 1);
    expect(r.stderr, startsWith('error:'));
    expect(await git(['rev-parse', 'HEAD']), head);
    expect(await git(['tag']), tags);
    expect(await git(['status', '--porcelain']), status);
    expect(pubspec(), before);
  }

  test('refuses off main', () async {
    await expectRefusal(() async {
      await makeRepo('0.1.0-SNAPSHOT');
      await git(['checkout', '-q', '-b', 'side']);
    });
  });

  test('refuses a dirty tree', () async {
    await expectRefusal(() async {
      await makeRepo('0.1.0-SNAPSHOT');
      File('${repo.path}/junk').writeAsStringSync('x');
    });
  });

  test('refuses a non-snapshot version', () async {
    await expectRefusal(() => makeRepo('0.1.0+1'));
  });

  test('refuses an existing tag', () async {
    await expectRefusal(() async {
      await makeRepo('0.1.0-SNAPSHOT');
      await git(['tag', 'v0.1.0']);
    });
  });
}
