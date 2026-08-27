import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/page_thumb_grid.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Delete selected pages with visual selection + confirmation (spec §10).
class DeletePagesScreen extends StatefulWidget {
  const DeletePagesScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<DeletePagesScreen> createState() => _DeletePagesScreenState();
}

class _DeletePagesScreenState extends State<DeletePagesScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  PageThumbnails? _thumbs;
  final Set<int> _selected = {};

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

  Future<void> _confirmAndDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete pages?'),
        content: Text(
          'This removes ${_selected.length} page${_selected.length == 1 ? '' : 's'} '
          'from a copy of your PDF. The original file is not changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;

    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Removing ${_selected.length} pages…');
        final bytes = await services.pdf.deletePages(
          source.file.bytes,
          _selected,
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_edited.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: [
              'Pages removed: ${_selected.length}',
              'Pages remaining: ${source.pageCount - _selected.length}',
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

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed:
                  (_selected.isNotEmpty && _selected.length < total && !isBusy)
                  ? _confirmAndDelete
                  : null,
              icon: const Icon(Icons.delete_sweep_rounded),
              label: Text(
                _selected.isEmpty
                    ? 'Select pages to delete'
                    : 'Delete ${_selected.length} page${_selected.length == 1 ? '' : 's'}',
              ),
            ),
      bottomNote: _selected.length == total && total > 0
          ? 'You cannot delete every page.'
          : null,
      children: [
        if (!hasResult) ...[
          PdfSourceField(source: source, onChanged: _setSource),
          if (source != null && _thumbs != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tap pages to mark them for deletion',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    if (_selected.length == total) {
                      _selected.clear();
                    } else {
                      _selected
                        ..clear()
                        ..addAll([for (var p = 1; p <= total; p++) p]);
                    }
                  }),
                  child: Text(
                    _selected.length == total ? 'Deselect all' : 'Select all',
                  ),
                ),
              ],
            ),
            PageThumbGrid(
              thumbnails: _thumbs!,
              pageCount: total,
              cellBuilder: (context, pageNumber, image) => PageThumbCell(
                pageNumber: pageNumber,
                image: image,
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
