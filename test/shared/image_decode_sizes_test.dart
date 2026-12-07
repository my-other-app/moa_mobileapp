import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The arguments of the call that opens at [start] (just after its `(`).
String _argsFrom(String source, int start) {
  var depth = 1;
  for (var i = start; i < source.length; i++) {
    final c = source[i];
    if (c == '(') depth++;
    if (c == ')' && --depth == 0) return source.substring(start, i);
  }
  return source.substring(start);
}

/// Files left out: the widget itself, and a picture whose slot is the
/// screen's width (a full-width cover in an AspectRatio), which the
/// screen-width fallback already fits.
const _skipped = {
  'lib/shared/widgets/app_network_image.dart',
  'lib/features/network/presentation/widgets/profile_view.dart',
};

void main() {
  test('every network picture is decoded at its slot, not the full upload', () {
    final unsized = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      if (_skipped.contains(file.path)) continue;
      final source = file.readAsStringSync();
      for (final m in RegExp(r'\bAppNetworkImage\(').allMatches(source)) {
        final args = _argsFrom(source, m.end);
        final sized =
            RegExp(r'\b(width|height|decodeWidth)\s*:').hasMatch(args);
        if (!sized) {
          final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
          unsized.add('${file.path}:$line');
        }
      }
    }
    expect(unsized, isEmpty,
        reason: 'give these a width/height (or decodeWidth) for their slot');
  });
}
