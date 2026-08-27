import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/file_pick_area.dart';
import '../../../core/widgets/status_views.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/picked_file.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/run_state_area.dart';

/// Merge multiple PDFs into one (spec §8).
class MergePdfScreen extends StatefulWidget {
  const MergePdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<MergePdfScreen> createState() => _MergePdfScreenState();
}

class _MergePdfScreenState extends State<MergePdfScreen> with ToolRunnerMixin {
  final List<PickedFile> _files = [];
  final Map<String, int> _pageCounts = {};
  bool _picking = false;

  Future<void> _add() async {
    final services = ServicesScope.of(context);
    setState(() => _picking = true);
    try {
      final picked = await services.filePicker.pickMany(extensions: ['pdf']);
      for (final f in picked) {
        if (!f.isPdf) continue;
        _files.add(f);
        try {
          final info = await services.pdf.inspect(f.bytes);
          _pageCounts[f.name] = info.pageCount;
        } catch (_) {
          _pageCounts[f.name] = 0;
        }
      }
      if (mounted) setState(() {});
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

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _files.length) return;
    setState(() {
      final f = _files.removeAt(index);
      _files.insert(target, f);
    });
  }

  Future<void> _merge() async {
    final services = ServicesScope.of(context);
    final inputs = _files.map((f) => f.bytes).toList();
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: '${_files.length} PDFs',
      task: (report) async {
        report(null, 'Merging ${_files.length} files…');
        final bytes = await services.pdf.merge(inputs);
        return [
          ProcessingResult(
            fileName: 'merged.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: ['Files merged: ${_files.length}'],
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canMerge = _files.length >= 2 && !isBusy;
    final showResultOnly = hasResult;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: showResultOnly
          ? null
          : FilledButton.icon(
              onPressed: canMerge ? _merge : null,
              icon: const Icon(Icons.merge_rounded),
              label: Text(
                _files.length < 2
                    ? 'Add at least 2 files'
                    : 'Merge ${_files.length} PDFs',
              ),
            ),
      children: [
        if (!showResultOnly) ...[
          if (_files.isEmpty)
            FilePickArea(
              onPick: _add,
              title: 'Select PDF files',
              hint: 'Choose two or more PDFs',
              busy: _picking,
            )
          else ...[
            ToolSection(
              title: 'Files (${_files.length})',
              trailing: TextButton.icon(
                onPressed: _picking ? null : _add,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _files.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SelectedFileTile(
                        file: _files[i],
                        subtitle:
                            '${_pageCounts[_files[i].name] ?? 0} pages • ${_files[i].readableSize}',
                        onMoveUp: i == 0 ? null : () => _move(i, -1),
                        onMoveDown: i == _files.length - 1
                            ? null
                            : () => _move(i, 1),
                        onRemove: () => setState(() {
                          _pageCounts.remove(_files[i].name);
                          _files.removeAt(i);
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              'Files are merged in the order shown above.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: '${_files.length} PDFs',
          onReset: () {
            resetRun();
            setState(() {
              _files.clear();
              _pageCounts.clear();
            });
          },
        ),
      ],
    );
  }
}
