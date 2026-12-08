// Regenerates lib/core/design/tokens.g.dart from tokens/dc/tokens.json and
// tokens/app/tokens.app.json. Run from the repo root:
//
//   dart run tool/tokens/generate.dart
//
// test/theme/tokens_generated_test.dart fails when the file is stale.
import 'dart:io';

import 'tokens_gen.dart';

void main() {
  final out = generateTokens(
    File(dcPath).readAsStringSync(),
    File(appPath).readAsStringSync(),
  );
  File(outPath)
    ..createSync(recursive: true)
    ..writeAsStringSync(out);
  stdout.writeln('wrote $outPath');
}
