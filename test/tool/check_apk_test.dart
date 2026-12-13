import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Runs tool/check_apk.sh with a fake aapt2 that prints canned dumps, shaped like
// the real aapt2 output.
void main() {
  final script = File('tool/check_apk.sh').absolute.path;
  late Directory dir;
  late String apk;
  late String aapt2;

  const internet =
      "uses-permission: name='android.permission.INTERNET'\n"
      "uses-permission: name='dev.normalcrazy.unfinished.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'\n";
  const noInternet =
      "uses-permission: name='dev.normalcrazy.unfinished.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'\n";
  const debuggable =
      '        A: http://schemas.android.com/apk/res/android:debuggable(0x0101000f)=true\n';
  const noBackup =
      '        A: http://schemas.android.com/apk/res/android:allowBackup(0x01010280)=false\n';
  const plain =
      '        A: http://schemas.android.com/apk/res/android:label(0x01010001)="Unfinished"\n';

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('check_apk_test');
    apk = '${dir.path}/app.apk';
    await File(apk).writeAsString('not really an apk');
    aapt2 = '${dir.path}/aapt2';
    // Prints $PERMISSIONS for `dump permissions`, $MANIFEST for `dump xmltree`.
    await File(aapt2).writeAsString(
      '#!/usr/bin/env bash\n'
      'case "\$2" in\n'
      '  permissions) printf "%s" "\$PERMISSIONS" ;;\n'
      '  xmltree) printf "%s" "\$MANIFEST" ;;\n'
      '  *) exit 2 ;;\n'
      'esac\n',
    );
    await Process.run('chmod', ['+x', aapt2]);
  });

  tearDownAll(() => dir.delete(recursive: true));

  Future<ProcessResult> check({
    String permissions = noInternet,
    String manifest = plain,
    String? path,
  }) => Process.run(
    'bash',
    [script, path ?? apk],
    environment: {
      'AAPT2': aapt2,
      'PERMISSIONS': permissions,
      'MANIFEST': manifest,
    },
  );

  test('a release-like APK passes', () async {
    final r = await check();
    expect(r.exitCode, 0, reason: '${r.stderr}');
  });

  test('INTERNET is refused', () async {
    final r = await check(permissions: internet);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('INTERNET'));
  });

  test('a debuggable APK is refused', () async {
    final r = await check(manifest: plain + debuggable);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('debuggable'));
  });

  test('turning off Auto Backup is refused', () async {
    final r = await check(manifest: plain + noBackup);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('Auto Backup'));
  });

  test('every problem is reported', () async {
    final r = await check(
      permissions: internet,
      manifest: debuggable + noBackup,
    );
    expect(r.exitCode, 1);
    expect(
      r.stderr,
      allOf(contains('INTERNET'), contains('debuggable'), contains('Backup')),
    );
  });

  test('a missing APK is an error', () async {
    final r = await check(path: '${dir.path}/missing.apk');
    expect(r.exitCode, 1);
    expect(r.stderr, contains('not found'));
  });
}
