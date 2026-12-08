import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/tokens/tokens_gen.dart';

/// Same guard as the website's tokens.test.js: tokens.g.dart must be what the
/// generator makes from the pinned sources. Fix: `dart run tool/tokens/generate.dart`.
void main() {
  final dc = File(dcPath).readAsStringSync();
  final app = File(appPath).readAsStringSync();
  final current = File(outPath).readAsStringSync();

  test('tokens.g.dart names the checksum of its sources', () {
    final line = RegExp(r'^// source-sha256: ([0-9a-f]{64})$', multiLine: true)
        .firstMatch(current);
    expect(line, isNotNull, reason: 'no checksum header in $outPath');
    expect(line!.group(1), sourceChecksum(dc, app),
        reason: '$outPath is stale: run `dart run tool/tokens/generate.dart`');
  });

  test('tokens.g.dart is the generator output (formatting aside)', () {
    String squash(String s) => s.replaceAll(RegExp(r'\s+'), '').replaceAll(',)', ')').replaceAll(',]', ']');
    expect(squash(current), squash(generateTokens(dc, app)),
        reason: '$outPath was edited by hand or is stale: run `dart run tool/tokens/generate.dart`');
  });

  test('the pinned tokens.json names its source commit', () {
    expect(dc, contains(r'"$pin"'));
    expect(RegExp(r'@ [0-9a-f]{40}').hasMatch(dc), isTrue);
  });
}
