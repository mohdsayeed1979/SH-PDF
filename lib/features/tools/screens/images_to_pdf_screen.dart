import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/file_pick_area.dart';
import '../../../core/widgets/status_views.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/picked_file.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/image_to_pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/run_state_area.dart';

/// Combine multiple images into one PDF (spec §7).
class ImagesToPdfScreen extends StatefulWidget {
  const ImagesToPdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<ImagesToPdfScreen> createState() => _ImagesToPdfScreenState();
}

class _ImagesToPdfScreenState extends State<ImagesToPdfScreen>
    with ToolRunnerMixin {
  final List<PickedFile> _images = [];
  bool _picking = false;
  PdfPageSizeOption _pageSize = PdfPageSizeOption.auto;
  PageFit _fit = PageFit.fitWithMargin;

  Future<void> _add() async {
    final services = ServicesScope.of(context);
    setState(() => _picking = true);
    try {
      final picked = await services.filePicker.pickMany(
        extensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp'],
      );
      setState(() => _images.addAll(picked.where((f) => f.isImage)));
    } catch (e) {
      if (mounted) {
        showResultSnackBar(
          context,
          message: e.toString().replaceFirst('AppException: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _move(int i, int delta) {
    final t = i + delta;
    if (t < 0 || t >= _images.length) return;
    setState(() => _images.insert(t, _images.removeAt(i)));
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: '${_images.length} images',
      task: (report) async {
        report(null, 'Building PDF from ${_images.length} images…');
        final result = await services.conversion.imagesToPdf(
          _images,
          options: ImagesToPdfOptions(pageSize: _pageSize, fit: _fit),
          outputName: 'images',
        );
        return [result];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final canRun = _images.isNotEmpty && !isBusy;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: canRun ? _run : null,
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text(
                _images.isEmpty
                    ? 'Add images'
                    : 'Create PDF from ${_images.length} image${_images.length == 1 ? '' : 's'}',
              ),
            ),
      children: [
        if (!hasResult) ...[
          if (_images.isEmpty)
            FilePickArea(
              onPick: _add,
              title: 'Select images',
              hint: 'JPG, PNG, WEBP or BMP',
              icon: Icons.add_photo_alternate_rounded,
              busy: _picking,
            )
          else ...[
            ToolSection(
              title: 'Images (${_images.length})',
              trailing: TextButton.icon(
                onPressed: _picking ? null : _add,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _images.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SelectedFileTile(
                        file: _images[i],
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.memory(
                            _images[i].bytes,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        ),
                        onMoveUp: i == 0 ? null : () => _move(i, -1),
                        onMoveDown: i == _images.length - 1
                            ? null
                            : () => _move(i, 1),
                        onRemove: () => setState(() => _images.removeAt(i)),
                      ),
                    ),
                ],
              ),
            ),
            ToolSection(
              title: 'Page size',
              child: SegmentedButton<PdfPageSizeOption>(
                segments: const [
                  ButtonSegment(
                    value: PdfPageSizeOption.auto,
                    label: Text('Match image'),
                  ),
                  ButtonSegment(value: PdfPageSizeOption.a4, label: Text('A4')),
                  ButtonSegment(
                    value: PdfPageSizeOption.letter,
                    label: Text('Letter'),
                  ),
                ],
                selected: {_pageSize},
                onSelectionChanged: (s) => setState(() => _pageSize = s.first),
              ),
            ),
            if (_pageSize != PdfPageSizeOption.auto)
              ToolSection(
                title: 'Image fit',
                child: SegmentedButton<PageFit>(
                  segments: const [
                    ButtonSegment(
                      value: PageFit.fitWithMargin,
                      label: Text('Fit with margin'),
                    ),
                    ButtonSegment(
                      value: PageFit.fillPage,
                      label: Text('Fill page'),
                    ),
                  ],
                  selected: {_fit},
                  onSelectionChanged: (s) => setState(() => _fit = s.first),
                ),
              ),
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: '${_images.length} images',
          onReset: () {
            resetRun();
            setState(() => _images.clear());
          },
        ),
      ],
    );
  }
}
