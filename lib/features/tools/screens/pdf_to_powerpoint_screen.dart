import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// PDF → PowerPoint (spec §7). Each page becomes a full-bleed image on a slide.
class PdfToPowerpointScreen extends StatefulWidget {
  const PdfToPowerpointScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<PdfToPowerpointScreen> createState() => _PdfToPowerpointScreenState();
}

class _PdfToPowerpointScreenState extends State<PdfToPowerpointScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  double _dpi = 150;

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(0, 'Rendering slides…');
        final total = source.pageCount;
        final result = await services.conversion.pdfToPowerpoint(
          source.file,
          dpi: _dpi,
          onProgress: (done, t) => report(
            done / (t == 0 ? 1 : t),
            'Rendering slide $done of ${total == 0 ? t : total}…',
          ),
        );
        return [result];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = _source;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: (source != null && !isBusy) ? _run : null,
              icon: const Icon(Icons.slideshow_rounded),
              label: const Text('Convert to PowerPoint'),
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
              title: 'Slide image quality — ${_dpi.round()} DPI',
              child: Slider(
                value: _dpi,
                min: 96,
                max: 240,
                divisions: 12,
                label: '${_dpi.round()} DPI',
                onChanged: (v) => setState(() => _dpi = v),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Each PDF page is placed as an image on its own slide, in '
                    'order. The result is a valid .pptx, but the slide content '
                    'is an image — the text is not editable in PowerPoint.',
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
