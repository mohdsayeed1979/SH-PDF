import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_service.dart';
import '../tool_runner.dart';
import '../widgets/page_thumb_grid.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// One page slot in the working order.
class _PageSlot {
  _PageSlot(this.sourcePage);
  final int sourcePage; // 1-based page in the original document
  int quarterTurns = 0; // 0..3
}

/// Reorder / rotate / drop pages with drag and drop (spec §12).
class ArrangePagesScreen extends StatefulWidget {
  const ArrangePagesScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<ArrangePagesScreen> createState() => _ArrangePagesScreenState();
}

class _ArrangePagesScreenState extends State<ArrangePagesScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  PageThumbnails? _thumbs;
  List<_PageSlot> _slots = [];

  void _setSource(PdfSource? s) {
    setState(() {
      _source = s;
      _thumbs = s == null
          ? null
          : PageThumbnails(s.file.bytes, password: s.password);
      _slots = s == null
          ? []
          : [for (var p = 1; p <= s.pageCount; p++) _PageSlot(p)];
    });
    if (s != null) _thumbs!.load(context);
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    final order = _slots.map((s) => s.sourcePage).toList();
    final rotations = <int, QuarterTurn>{};
    for (final slot in _slots) {
      if (slot.quarterTurns % 4 != 0) {
        rotations[slot.sourcePage] = switch (slot.quarterTurns % 4) {
          1 => QuarterTurn.cw90,
          2 => QuarterTurn.cw180,
          _ => QuarterTurn.cw270,
        };
      }
    }
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Rebuilding document…');
        final bytes = await services.pdf.reorderPages(
          source.file.bytes,
          order,
          rotations: rotations,
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_arranged.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: [
              'Pages in output: ${order.length}',
              if (rotations.isNotEmpty) 'Rotated pages: ${rotations.length}',
            ],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final ready = source != null && _slots.isNotEmpty && !isBusy;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.save_rounded),
              label: const Text('Save arranged PDF'),
            ),
      bottomNote: source != null && _slots.isEmpty
          ? 'Add at least one page to continue.'
          : null,
      children: [
        if (!hasResult) ...[
          PdfSourceField(source: source, onChanged: _setSource),
          if (source != null && _thumbs != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Drag to reorder. Use the buttons to rotate or remove a page.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            AnimatedBuilder(
              animation: _thumbs!,
              builder: (context, _) => ReorderableListView.builder(
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: _slots.length,
                onReorder: (oldIndex, newIndex) => setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final slot = _slots.removeAt(oldIndex);
                  _slots.insert(newIndex, slot);
                }),
                itemBuilder: (context, i) {
                  final slot = _slots[i];
                  return _SlotRow(
                    key: ValueKey('slot_${slot.sourcePage}_$i'),
                    index: i,
                    positionLabel: '${i + 1}',
                    sourceLabel: 'p.${slot.sourcePage}',
                    image: _thumbs!.thumb(slot.sourcePage),
                    quarterTurns: slot.quarterTurns % 4,
                    onRotate: () => setState(() => slot.quarterTurns++),
                    onDelete: _slots.length == 1
                        ? null
                        : () => setState(() => _slots.removeAt(i)),
                  );
                },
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

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    super.key,
    required this.index,
    required this.positionLabel,
    required this.sourceLabel,
    required this.image,
    required this.quarterTurns,
    required this.onRotate,
    required this.onDelete,
  });

  final int index;
  final String positionLabel;
  final String sourceLabel;
  final Uint8List? image;
  final int quarterTurns;
  final VoidCallback onRotate;
  final VoidCallback? onDelete;

  Widget _thumb() {
    final bytes = image;
    if (bytes == null) {
      return const Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return ClipRRect(
      borderRadius: AppRadius.smAll,
      child: RotatedBox(
        quarterTurns: quarterTurns,
        child: Image.memory(bytes, fit: BoxFit.cover),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.drag_indicator_rounded),
              ),
            ),
            SizedBox(width: 44, height: 58, child: _thumb()),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Position $positionLabel',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    'Original $sourceLabel'
                    '${quarterTurns != 0 ? ' • rotated ${quarterTurns * 90}°' : ''}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRotate,
              icon: const Icon(Icons.rotate_right_rounded, size: 20),
              tooltip: 'Rotate',
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              tooltip: 'Remove',
            ),
          ],
        ),
      ),
    );
  }
}
