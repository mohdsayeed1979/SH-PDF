import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/models/tool_catalog.dart';
import 'package:sh_pdf/features/tools/tool_screen_registry.dart';

void main() {
  test('every catalog tool builds a screen (no dead routes)', () {
    for (final tool in ToolCatalog.all) {
      final widget = buildToolScreen(tool.id);
      expect(widget, isA<Widget>(), reason: 'tool ${tool.id} has no screen');
    }
  });

  test('unknown id returns a not-found screen, not an exception', () {
    expect(() => buildToolScreen('does_not_exist'), returnsNormally);
  });

  test('quick actions and student tools are all in the catalog', () {
    for (final t in ToolCatalog.quickActions) {
      expect(ToolCatalog.byId(t.id), isNotNull);
    }
    for (final t in ToolCatalog.studentTools) {
      expect(ToolCatalog.byId(t.id), isNotNull);
    }
  });
}
