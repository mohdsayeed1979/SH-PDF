import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/page_range_parser.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

enum SplitMode { everyPage, ranges, extract }

/// Split a PDF (spec §9): every page, by range groups, or extract into one file.
class SplitPdfScreen extends StatefulWidget {
  const SplitPdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<SplitPdfScreen> createState() => _SplitPdfScreenState();
}

class _SplitPdfScreenState extends State<SplitPdfScreen> with ToolRunnerMixin {
  PdfSource? _source;
  SplitMode _mode = SplitMode.ranges;
  final _rangeController = TextEditingController(text: '1-1');
  String? _rangeError;

  @override
  void dispose() {
    _rangeController.dispose();
    super.dispose();
  }

  void _validate() {
    if (_source == null || _mode == SplitMode.everyPage) {
      setState(() => _rangeError = null);
      return;
    }
    try {
      PageRangeParser.parse(
        _rangeController.text,
        pageCount: _source!.pageCount,
      );
      setState(() => _rangeError = null);
    } catch (e) {
      setState(
        () => _rangeError = e
            .toString()
            .replaceFirst('AppException: ', '')
            .split(': ')
            .last,
      );
    }
  }

  /// Parse the text box into groups. For "ranges" each comma/newline group is a
  /// separate output file; for "extract" everything is one file.
  List<List<int>> _buildRanges() {
    final text = _rangeController.text;
    final total = _source!.pageCount;
    if (_mode == SplitMode.extract) {
      return [PageRangeParser.parse(text, pageCount: total)];
    }
    // ranges: split on newlines/commas into groups
    final groups = text
        .split(RegExp(r'[\n,]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return [for (final g in groups) PageRangeParser.parse(g, pageCount: total)];
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Splitting…');
        if (_mode == SplitMode.everyPage) {
          final parts = await services.pdf.splitEveryPage(
            source.file.bytes,
            password: source.password,
          );
          return [
            for (var i = 0; i < parts.length; i++)
              ProcessingResult(
                fileName: '${source.file.baseName}_page_${i + 1}.pdf',
                bytes: parts[i],
                mimeType: 'application/pdf',
              ),
          ];
        }
        final ranges = _buildRanges();
        final parts = await services.pdf.split(
          source.file.bytes,
          ranges,
          password: source.password,
        );
        if (_mode == SplitMode.extract) {
          return [
            ProcessingResult(
              fileName: '${source.file.baseName}_extract.pdf',
              bytes: parts.first,
              mimeType: 'application/pdf',
              summaryLines: ['Pages: ${ranges.first.length}'],
            ),
          ];
        }
        return [
          for (var i = 0; i < parts.length; i++)
            ProcessingResult(
              fileName: '${source.file.baseName}_part_${i + 1}.pdf',
              bytes: parts[i],
              mimeType: 'application/pdf',
            ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready =
        _source != null &&
        !isBusy &&
        (_mode == SplitMode.everyPage || _rangeError == null);

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.call_split_rounded),
              label: const Text('Split PDF'),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(
            source: _source,
            onChanged: (s) {
              setState(() => _source = s);
              _validate();
            },
          ),
          if (_source != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ToolSection(
              title: 'How to split',
              child: RadioGroup<SplitMode>(
                groupValue: _mode,
                onChanged: (v) => setState(() {
                  _mode = v ?? SplitMode.ranges;
                  _validate();
                }),
                child: const Column(
                  children: [
                    RadioListTile<SplitMode>(
                      value: SplitMode.ranges,
                      contentPadding: EdgeInsets.zero,
                      title: Text('By ranges — one file per group'),
                      subtitle: Text('e.g. lines "1-5", "8-10", "15"'),
                    ),
                    RadioListTile<SplitMode>(
                      value: SplitMode.extract,
                      contentPadding: EdgeInsets.zero,
                      title: Text('Extract pages — one combined file'),
                    ),
                    RadioListTile<SplitMode>(
                      value: SplitMode.everyPage,
                      contentPadding: EdgeInsets.zero,
                      title: Text('Every page — one file per page'),
                    ),
                  ],
                ),
              ),
            ),
            if (_mode != SplitMode.everyPage)
              ToolSection(
                title: 'Pages',
                child: TextField(
                  controller: _rangeController,
                  minLines: 2,
                  maxLines: 5,
                  onChanged: (_) => _validate(),
                  decoration: InputDecoration(
                    hintText: '1-5\n8-10\n15',
                    errorText: _rangeError,
                    helperText:
                        'Document has ${_source!.pageCount} pages. Commas or new lines separate groups.',
                    helperMaxLines: 2,
                  ),
                ),
              ),
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: _source?.file.name ?? '',
          onReset: () {
            resetRun();
            setState(() => _source = null);
          },
        ),
        if (!hasResult && _source == null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              'Ranges are validated before processing.',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
