import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Probe for the shared golden-comparator check. Not app code, not shipped, and
/// not merged: the comparator below is the shape the check exists to report.

class _WritesEveryFrame extends GoldenFileComparator {
  _WritesEveryFrame(super.baseDirectory);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final file = File('build/shots/${golden.pathSegments.last}');
    await file.create(recursive: true);
    await file.writeAsBytes(imageBytes);
    return true;
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {}
}

void main() {
  testWidgets('golden comparator probe', (tester) async {
    goldenFileComparator = _WritesEveryFrame(Uri.parse('test/'));
    await tester.pumpWidget(const RepaintBoundary(
      child: MaterialApp(home: Center(child: Text('probe'))),
    ));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('goldens/probe.png'),
    );
  });
}
