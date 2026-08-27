import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/page_thumb_grid.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Rotate all or selected pages (spec §13).
class RotatePagesScreen extends StatefulWidget {
  const RotatePagesScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<RotatePagesScreen> createState() => _RotatePagesScreenState();
}

class _RotatePagesScreenState extends State<RotatePagesScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  PageThumbnails? _thumbs;
  bool _allPages = true;
  final Set<int> _selected = {};
  QuarterTurn _turn = QuarterTurn.cw90;

  void _setSource(PdfSource? s) {
    setState(() {
      _source = s;
      _selected.clear();
      _thumbs = s == null
          ? null
          : PageThumbnails(s.file.bytes, password: s.password);
    });
    if (s != null) _thumbs!.load(context);
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    final pages = _allPages ? null : _selected.toList();
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Rotating pages…');
        final bytes = await services.pdf.rotatePages(
          source.file.bytes,
          turn: _turn,
          pages: pages,
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_rotated.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: [
              'Rotation: ${_turn.degrees}° clockwise',
              _allPages
                  ? 'Applied to all ${source.pageCount} pages'
                  : 'Applied to ${_selected.length} pages',
            ],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final total = source?.pageCount ?? 0;
    final ready =
        source != null && !isBusy && (_allPages || _selected.isNotEmpty);

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
              label: const Text('Rotate pages'),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(source: source, onChanged: _setSource),
          if (source != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ToolSection(
              title: 'Direction',
              child: SegmentedButton<QuarterTurn>(
                segments: const [
                  ButtonSegment(
                    value: QuarterTurn.cw270,
                    icon: Icon(Icons.rotate_90_degrees_ccw_rounded),
                    label: Text('Left'),
                  ),
                  ButtonSegment(
                    value: QuarterTurn.cw90,
                    icon: Icon(Icons.rotate_90_degrees_cw_rounded),
                    label: Text('Right'),
                  ),
                  ButtonSegment(
                    value: QuarterTurn.cw180,
                    icon: Icon(Icons.flip_camera_android_rounded),
                    label: Text('180°'),
                  ),
                ],
                selected: {_turn},
                onSelectionChanged: (s) => setState(() => _turn = s.first),
              ),
            ),
            ToolSection(
              title: 'Which pages',
              child: RadioGroup<bool>(
                groupValue: _allPages,
                onChanged: (v) => setState(() => _allPages = v ?? true),
                child: Column(
                  children: [
                    const RadioListTile<bool>(
                      value: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('All pages'),
                    ),
                    RadioListTile<bool>(
                      value: false,
                      contentPadding: EdgeInsets.zero,
                      title: Text('Selected pages (${_selected.length})'),
                    ),
                  ],
                ),
              ),
            ),
            if (!_allPages && _thumbs != null)
              PageThumbGrid(
                thumbnails: _thumbs!,
                pageCount: total,
                cellBuilder: (context, pageNumber, image) => PageThumbCell(
                  pageNumber: pageNumber,
                  image: image,
                  quarterTurns: _selected.contains(pageNumber)
                      ? _turn.degrees ~/ 90
                      : 0,
                  selected: _selected.contains(pageNumber),
                  onTap: () => setState(() {
                    if (!_selected.remove(pageNumber)) {
                      _selected.add(pageNumber);
                    }
                  }),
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
            _setSource(null);
          },
        ),
      ],
    );
  }
}
