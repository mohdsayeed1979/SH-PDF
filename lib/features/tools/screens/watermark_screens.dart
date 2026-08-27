import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/coming_soon.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Add a text watermark (spec §15).
class AddWatermarkScreen extends StatefulWidget {
  const AddWatermarkScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<AddWatermarkScreen> createState() => _AddWatermarkScreenState();
}

class _AddWatermarkScreenState extends State<AddWatermarkScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  final _text = TextEditingController(text: 'CONFIDENTIAL');
  double _fontSize = 48;
  double _opacity = 0.25;
  double _rotation = -45;
  PagePosition _position = PagePosition.center;
  final List<List<int>> _colors = const [
    [128, 128, 128],
    [220, 38, 38],
    [37, 99, 235],
    [22, 163, 74],
  ];
  int _colorIndex = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Stamping watermark…');
        final bytes = await services.pdf.addTextWatermark(
          source.file.bytes,
          WatermarkOptions(
            text: _text.text,
            fontSize: _fontSize,
            opacity: _opacity,
            rotationDegrees: _rotation,
            position: _position,
            color: _colors[_colorIndex],
          ),
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_watermarked.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: [
              'Watermark applied to all ${source.pageCount} pages',
            ],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final ready = source != null && _text.text.trim().isNotEmpty && !isBusy;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.branding_watermark_rounded),
              label: const Text('Add watermark'),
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
              title: 'Text',
              child: TextField(
                controller: _text,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Watermark text'),
              ),
            ),
            ToolSection(
              title: 'Colour',
              child: Row(
                children: [
                  for (var i = 0; i < _colors.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: GestureDetector(
                        onTap: () => setState(() => _colorIndex = i),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color.fromARGB(
                              255,
                              _colors[i][0],
                              _colors[i][1],
                              _colors[i][2],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _colorIndex == i
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ToolSection(
              title: 'Font size — ${_fontSize.round()}',
              child: Slider(
                value: _fontSize,
                min: 16,
                max: 120,
                onChanged: (v) => setState(() => _fontSize = v),
              ),
            ),
            ToolSection(
              title: 'Opacity — ${(_opacity * 100).round()}%',
              child: Slider(
                value: _opacity,
                min: 0.05,
                max: 1,
                onChanged: (v) => setState(() => _opacity = v),
              ),
            ),
            ToolSection(
              title: 'Rotation — ${_rotation.round()}°',
              child: Slider(
                value: _rotation,
                min: -90,
                max: 90,
                divisions: 36,
                onChanged: (v) => setState(() => _rotation = v),
              ),
            ),
            ToolSection(
              title: 'Position',
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final p in const [
                    PagePosition.center,
                    PagePosition.topCenter,
                    PagePosition.bottomCenter,
                  ])
                    ChoiceChip(
                      label: Text(p.name),
                      selected: _position == p,
                      onSelected: (_) => setState(() => _position = p),
                    ),
                ],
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

/// Remove watermark annotations where technically possible (spec §16).
class RemoveWatermarkScreen extends StatefulWidget {
  const RemoveWatermarkScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<RemoveWatermarkScreen> createState() => _RemoveWatermarkScreenState();
}

class _RemoveWatermarkScreenState extends State<RemoveWatermarkScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  String? _note;

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    setState(() => _note = null);
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Scanning for watermark annotations…');
        final result = await services.pdf.removeWatermarkAnnotations(
          source.file.bytes,
          password: source.password,
        );
        if (result.flattenedWatermarkLikely) {
          _note =
              'No removable watermark annotations were found. If a watermark is '
              'still visible it is painted into the page content and cannot be '
              'removed without destroying the page.';
        } else {
          _note =
              'Removed ${result.annotationsRemoved} annotation'
              '${result.annotationsRemoved == 1 ? '' : 's'}.';
        }
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_cleaned.pdf',
            bytes: result.bytes,
            mimeType: 'application/pdf',
            summaryLines: [_note!],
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
              icon: const Icon(Icons.format_color_reset_rounded),
              label: const Text('Attempt removal'),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(
            source: source,
            onChanged: (s) => setState(() => _source = s),
          ),
          const SizedBox(height: AppSpacing.md),
          const ComingSoonView(
            title: 'Partial support',
            explanation:
                'SH PDF can remove watermark annotations (separate PDF objects). '
                'Watermarks that were flattened into the page image cannot be '
                'removed on-device — this is a limitation of PDF itself, not a '
                'missing feature.',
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
