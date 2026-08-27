import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/conversion/conversion_service.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Render each PDF page to an image (spec §7).
class PdfToImagesScreen extends StatefulWidget {
  const PdfToImagesScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<PdfToImagesScreen> createState() => _PdfToImagesScreenState();
}

class _PdfToImagesScreenState extends State<PdfToImagesScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  RasterImageFormat _format = RasterImageFormat.png;
  double _dpi = 150;

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        final out = <ProcessingResult>[];
        final total = source.pageCount;
        await for (final r in services.conversion.pdfToImages(
          source.file,
          format: _format,
          dpi: _dpi,
        )) {
          out.add(r);
          report(out.length / total, 'Rendering page ${out.length} of $total…');
        }
        return out;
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
              icon: const Icon(Icons.image_rounded),
              label: const Text('Convert to images'),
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
              title: 'Format',
              child: SegmentedButton<RasterImageFormat>(
                segments: const [
                  ButtonSegment(
                    value: RasterImageFormat.png,
                    label: Text('PNG'),
                  ),
                  ButtonSegment(
                    value: RasterImageFormat.jpg,
                    label: Text('JPG'),
                  ),
                ],
                selected: {_format},
                onSelectionChanged: (s) => setState(() => _format = s.first),
              ),
            ),
            ToolSection(
              title: 'Resolution — ${_dpi.round()} DPI',
              child: Slider(
                value: _dpi,
                min: 72,
                max: 300,
                divisions: 19,
                label: '${_dpi.round()} DPI',
                onChanged: (v) => setState(() => _dpi = v),
              ),
            ),
            Text(
              '${source.pageCount} image${source.pageCount == 1 ? '' : 's'} '
              'will be produced.',
              style: Theme.of(context).textTheme.bodySmall,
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
