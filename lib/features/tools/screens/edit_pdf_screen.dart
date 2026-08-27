import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../../../services/pdf/pdf_overlay_service.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Additive PDF editor (spec §17 & §18).
///
/// [textOnly] backs the "Edit Text in PDF" tool, which is deliberately scoped to
/// *adding* text overlays. Editing text objects already inside the PDF is not
/// supported by the cross-platform engine and is called out in the UI.
class EditPdfScreen extends StatefulWidget {
  const EditPdfScreen({super.key, required this.tool, this.textOnly = false});
  final Tool tool;
  final bool textOnly;

  @override
  State<EditPdfScreen> createState() => _EditPdfScreenState();
}

class _EditPdfScreenState extends State<EditPdfScreen> with ToolRunnerMixin {
  PdfSource? _source;
  int _page = 1;
  final List<OverlayItem> _items = [];
  final List<OverlayItem> _redo = [];

  // New-element form state
  OverlayKind _kind = OverlayKind.text;
  final _text = TextEditingController(text: 'Text');
  double _x = 0.15;
  double _y = 0.15;
  double _fontSize = 16;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    setState(() {
      _items.add(
        OverlayItem(
          kind: _kind,
          pageNumber: _page,
          xFraction: _x,
          yFraction: _y,
          text: _text.text,
          fontSize: _fontSize,
          widthFraction: _kind == OverlayKind.text ? 0.5 : 0.25,
          heightFraction: _kind == OverlayKind.text ? 0.06 : 0.12,
          opacity: _kind == OverlayKind.highlight ? 0.35 : 1.0,
        ),
      );
      _redo.clear();
    });
  }

  void _undo() {
    if (_items.isEmpty) return;
    setState(() => _redo.add(_items.removeLast()));
  }

  void _redoAction() {
    if (_redo.isEmpty) return;
    setState(() => _items.add(_redo.removeLast()));
  }

  Future<void> _apply() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Applying ${_items.length} element(s)…');
        final bytes = await services.overlay.apply(
          source.file.bytes,
          List.of(_items),
          password: source.password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_edited.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: ['Elements added: ${_items.length}'],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = _source;
    final kinds = widget.textOnly
        ? const [OverlayKind.text]
        : OverlayKind.values;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: (source != null && _items.isNotEmpty && !isBusy)
                  ? _apply
                  : null,
              icon: const Icon(Icons.check_rounded),
              label: Text(
                _items.isEmpty
                    ? 'Add an element first'
                    : 'Apply ${_items.length} element${_items.length == 1 ? '' : 's'}',
              ),
            ),
      children: [
        if (!hasResult) ...[
          PdfSourceField(
            source: source,
            onChanged: (s) => setState(() {
              _source = s;
              _page = 1;
              _items.clear();
              _redo.clear();
            }),
          ),
          if (widget.textOnly)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Text(
                  'This tool adds new text on top of the PDF. Changing text that '
                  'is already inside the PDF is not supported by the on-device '
                  'engine — see the documentation for details.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          if (source != null) ...[
            const SizedBox(height: AppSpacing.lg),
            if (source.pageCount > 1)
              ToolSection(
                title: 'Page $_page of ${source.pageCount}',
                child: Slider(
                  value: _page.toDouble(),
                  min: 1,
                  max: source.pageCount.toDouble(),
                  divisions: source.pageCount - 1,
                  label: '$_page',
                  onChanged: (v) => setState(() => _page = v.round()),
                ),
              ),
            ToolSection(
              title: 'Element type',
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final k in kinds)
                    ChoiceChip(
                      label: Text(k.name),
                      selected: _kind == k,
                      onSelected: (_) => setState(() => _kind = k),
                    ),
                ],
              ),
            ),
            if (_kind == OverlayKind.text || _kind == OverlayKind.highlight)
              ToolSection(
                title: 'Text',
                child: TextField(
                  controller: _text,
                  decoration: const InputDecoration(hintText: 'Enter text'),
                ),
              ),
            if (_kind == OverlayKind.text)
              ToolSection(
                title: 'Font size — ${_fontSize.round()}',
                child: Slider(
                  value: _fontSize,
                  min: 8,
                  max: 48,
                  onChanged: (v) => setState(() => _fontSize = v),
                ),
              ),
            ToolSection(
              title: 'Horizontal — ${(_x * 100).round()}%',
              child: Slider(
                value: _x,
                onChanged: (v) => setState(() => _x = v),
              ),
            ),
            ToolSection(
              title: 'Vertical — ${(_y * 100).round()}% from top',
              child: Slider(
                value: _y,
                onChanged: (v) => setState(() => _y = v),
              ),
            ),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: _add,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add element'),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _items.isEmpty ? null : _undo,
                  icon: const Icon(Icons.undo_rounded),
                  tooltip: 'Undo',
                ),
                IconButton(
                  onPressed: _redo.isEmpty ? null : _redoAction,
                  icon: const Icon(Icons.redo_rounded),
                  tooltip: 'Redo',
                ),
              ],
            ),
            if (_items.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Elements on this document',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              for (var i = 0; i < _items.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_iconFor(_items[i].kind), size: 20),
                  title: Text(
                    '${_items[i].kind.name} • page ${_items[i].pageNumber}'
                    '${_items[i].text.isNotEmpty ? ' • "${_items[i].text}"' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _items.removeAt(i)),
                  ),
                ),
            ],
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: source?.file.name ?? '',
          onReset: () {
            resetRun();
            setState(() {
              _source = null;
              _items.clear();
              _redo.clear();
            });
          },
        ),
      ],
    );
  }

  IconData _iconFor(OverlayKind k) => switch (k) {
    OverlayKind.text => Icons.text_fields_rounded,
    OverlayKind.image => Icons.image_rounded,
    OverlayKind.rectangle => Icons.crop_square_rounded,
    OverlayKind.line => Icons.horizontal_rule_rounded,
    OverlayKind.highlight => Icons.highlight_rounded,
  };
}
