import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// PDF → Word / PDF → Excel. Both are text-extraction based (spec §7).
/// [excel] selects which output the shared screen produces.
class PdfToOfficeScreen extends StatefulWidget {
  const PdfToOfficeScreen({super.key, required this.tool, required this.excel});
  final Tool tool;
  final bool excel;

  @override
  State<PdfToOfficeScreen> createState() => _PdfToOfficeScreenState();
}

class _PdfToOfficeScreenState extends State<PdfToOfficeScreen>
    with ToolRunnerMixin {
  PdfSource? _source;

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Extracting text from ${source.pageCount} pages…');
        final result = widget.excel
            ? await services.conversion.pdfToExcel(
                source.file,
                password: source.password,
              )
            : await services.conversion.pdfToWord(
                source.file,
                password: source.password,
              );
        return [result];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final theme = Theme.of(context);

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: (source != null && !isBusy) ? _run : null,
              icon: const Icon(Icons.sync_alt_rounded),
              label: Text(
                widget.excel ? 'Convert to Excel' : 'Convert to Word',
              ),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(
            source: source,
            onChanged: (s) => setState(() => _source = s),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    widget.excel
                        ? 'Text is extracted page-by-page into worksheets. Columns are '
                              'detected from spacing — check the result before relying on it.'
                        : 'A fully editable Word document is produced from the PDF text. '
                              'The original visual layout is not reproduced.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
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
