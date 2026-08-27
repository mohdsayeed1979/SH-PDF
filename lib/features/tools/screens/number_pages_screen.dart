import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Add page numbers with position / start / format / margin control (spec §11).
class NumberPagesScreen extends StatefulWidget {
  const NumberPagesScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<NumberPagesScreen> createState() => _NumberPagesScreenState();
}

class _NumberPagesScreenState extends State<NumberPagesScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  PagePosition _position = PagePosition.bottomCenter;
  int _startAt = 1;
  double _fontSize = 11;
  double _margin = 24;
  String _format = 'Page {n}';

  static const _formats = {
    'Page {n}': 'Page 1, Page 2…',
    '{n}': '1, 2, 3…',
    '{n} / {total}': '1 / 20, 2 / 20…',
    '- {n} -': '- 1 -, - 2 -…',
  };

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Numbering ${source.pageCount} pages…');
        final bytes = await services.pdf.addPageNumbers(
          source.file.bytes,
          PageNumberOptions(
            position: _position,
            startAt: _startAt,
            fontSize: _fontSize,
            margin: _margin,
            format: _format,
          ),
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_numbered.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: ['Numbered ${source.pageCount} pages'],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: (source != null && !isBusy) ? _run : null,
              icon: const Icon(Icons.format_list_numbered_rounded),
              label: const Text('Add page numbers'),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(
            source: source,
            onChanged: (s) => setState(() => _source = s),
          ),
          if (source != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ToolSection(
              title: 'Position',
              child: _PositionPicker(
                value: _position,
                onChanged: (p) => setState(() => _position = p),
              ),
            ),
            ToolSection(
              title: 'Format',
              child: RadioGroup<String>(
                groupValue: _format,
                onChanged: (v) => setState(() => _format = v ?? 'Page {n}'),
                child: Column(
                  children: [
                    for (final entry in _formats.entries)
                      RadioListTile<String>(
                        value: entry.key,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(entry.key),
                        subtitle: Text(entry.value),
                      ),
                  ],
                ),
              ),
            ),
            ToolSection(
              title: 'Start at',
              child: Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _startAt > 0
                        ? () => setState(() => _startAt--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 56,
                    child: Text(
                      '$_startAt',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _startAt++),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            ToolSection(
              title: 'Font size — ${_fontSize.round()} pt',
              child: Slider(
                value: _fontSize,
                min: 8,
                max: 24,
                divisions: 16,
                label: '${_fontSize.round()}',
                onChanged: (v) => setState(() => _fontSize = v),
              ),
            ),
            ToolSection(
              title: 'Margin — ${_margin.round()} pt',
              child: Slider(
                value: _margin,
                min: 8,
                max: 64,
                divisions: 14,
                label: '${_margin.round()}',
                onChanged: (v) => setState(() => _margin = v),
              ),
            ),
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: source?.file.name ?? '',
          onReset: () {
            resetRun();
            setState(() => _source = null);
          },
        ),
      ],
    );
  }
}

class _PositionPicker extends StatelessWidget {
  const _PositionPicker({required this.value, required this.onChanged});

  final PagePosition value;
  final ValueChanged<PagePosition> onChanged;

  static const _grid = [
    [PagePosition.topLeft, PagePosition.topCenter, PagePosition.topRight],
    [
      PagePosition.bottomLeft,
      PagePosition.bottomCenter,
      PagePosition.bottomRight,
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final row in _grid)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                for (final pos in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: OutlinedButton(
                        onPressed: () => onChanged(pos),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: value == pos
                              ? theme.colorScheme.primaryContainer
                              : null,
                        ),
                        child: Icon(
                          _iconFor(pos),
                          size: 18,
                          color: value == pos
                              ? theme.colorScheme.onPrimaryContainer
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  IconData _iconFor(PagePosition p) => switch (p) {
    PagePosition.topLeft => Icons.north_west_rounded,
    PagePosition.topCenter => Icons.north_rounded,
    PagePosition.topRight => Icons.north_east_rounded,
    PagePosition.bottomLeft => Icons.south_west_rounded,
    PagePosition.bottomCenter => Icons.south_rounded,
    PagePosition.bottomRight => Icons.south_east_rounded,
    PagePosition.center => Icons.center_focus_strong_rounded,
  };
}
