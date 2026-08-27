import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Compress a PDF with three levels; reports real before/after sizes (spec §14).
class CompressPdfScreen extends StatefulWidget {
  const CompressPdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<CompressPdfScreen> createState() => _CompressPdfScreenState();
}

class _CompressPdfScreenState extends State<CompressPdfScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  CompressionLevel _level = CompressionLevel.balanced;

  static const _levels = {
    CompressionLevel.low: (
      'High quality',
      'Light structural optimisation. Text stays selectable.',
    ),
    CompressionLevel.balanced: (
      'Balanced',
      'Best structural compression. Text stays selectable.',
    ),
    CompressionLevel.high: (
      'Smallest size',
      'Rasterises pages to JPEG — big savings on scans, but text is no longer selectable.',
    ),
  };

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Compressing…');
        final result = await services.compression.compress(
          source.file.bytes,
          level: _level,
          outputName: '${source.file.baseName}_compressed',
          password: source.password,
        );
        return [result];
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
              icon: const Icon(Icons.compress_rounded),
              label: const Text('Compress PDF'),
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
              title: 'Compression level',
              child: RadioGroup<CompressionLevel>(
                groupValue: _level,
                onChanged: (v) =>
                    setState(() => _level = v ?? CompressionLevel.balanced),
                child: Column(
                  children: [
                    for (final entry in _levels.entries)
                      RadioListTile<CompressionLevel>(
                        value: entry.key,
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.value.$1),
                        subtitle: Text(entry.value.$2),
                        isThreeLine: true,
                      ),
                  ],
                ),
              ),
            ),
            Text(
              'Current size: ${source.file.readableSize}. '
              'If the file cannot be reduced, the original is returned unchanged.',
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
