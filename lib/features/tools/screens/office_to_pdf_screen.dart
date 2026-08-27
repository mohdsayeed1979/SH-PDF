import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/file_pick_area.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/picked_file.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/run_state_area.dart';

/// Kind of Office → PDF conversion this screen instance handles.
enum OfficeKind { word, excel, powerpoint }

/// Word / Excel / PowerPoint → PDF (spec §4, §5, §6). Runs on device.
class OfficeToPdfScreen extends StatefulWidget {
  const OfficeToPdfScreen({super.key, required this.tool, required this.kind});

  final Tool tool;
  final OfficeKind kind;

  @override
  State<OfficeToPdfScreen> createState() => _OfficeToPdfScreenState();
}

class _OfficeToPdfScreenState extends State<OfficeToPdfScreen>
    with ToolRunnerMixin {
  PickedFile? _file;
  bool _picking = false;
  String? _pickError;

  List<String> get _extensions => switch (widget.kind) {
    OfficeKind.word => const ['docx', 'doc'],
    OfficeKind.excel => const ['xlsx', 'xls'],
    OfficeKind.powerpoint => const ['pptx', 'ppt'],
  };

  String get _label => switch (widget.kind) {
    OfficeKind.word => 'Word',
    OfficeKind.excel => 'Excel',
    OfficeKind.powerpoint => 'PowerPoint',
  };

  ({String title, String body}) get _note => switch (widget.kind) {
    OfficeKind.word => (
      title: 'What is converted',
      body:
          'Text, headings, bold/italic/underline, paragraph alignment, '
          'lists, tables and embedded images. Exact fonts, colours, '
          'headers/footers and precise spacing are simplified. Non-Latin '
          'scripts need a bundled font. Legacy .doc must be re-saved as '
          '.docx.',
    ),
    OfficeKind.excel => (
      title: 'What is converted',
      body:
          'Every worksheet, all cell values and the row/column grid. '
          'Cell styling, column widths, merged cells, charts and images '
          'are not reproduced. Formula cells show their last saved value. '
          'Legacy .xls must be re-saved as .xlsx.',
    ),
    OfficeKind.powerpoint => (
      title: 'What is converted',
      body:
          'One page per slide, in order, with each slide’s text and '
          'images. Exact layout, theme, colours, tables, charts, '
          'animations and speaker notes are not reproduced — this is a '
          'readable export, not a pixel-perfect render. Legacy .ppt is '
          'not supported.',
    ),
  };

  Future<void> _pick() async {
    final services = ServicesScope.of(context);
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final file = await services.filePicker.pickOne(extensions: _extensions);
      if (file == null) return;
      if (!_extensions.contains(file.extension)) {
        throw UnsupportedFormatException(
          'Choose a $_label file (${_extensions.map((e) => '.$e').join(' or ')}).',
        );
      }
      setState(() => _file = file);
    } on AppException catch (e) {
      setState(() => _pickError = e.message);
    } catch (_) {
      setState(() => _pickError = 'That file could not be read.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final file = _file!;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: file.name,
      task: (report) async {
        report(null, 'Converting $_label to PDF…');
        final result = await services.conversion.officeToPdf(file);
        return [result];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = _note;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: (_file != null && !isBusy) ? _run : null,
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text('Convert to PDF'),
            ),
      children: [
        if (!hasResult) ...[
          if (_file == null)
            Column(
              children: [
                FilePickArea(
                  onPick: _pick,
                  title: 'Select a $_label file',
                  hint: _extensions.map((e) => '.$e').join('  •  '),
                  icon: Icons.upload_file_rounded,
                  busy: _picking,
                ),
                if (_pickError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _pickError!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            )
          else
            SelectedFileTile(
              file: _file!,
              onRemove: () => setState(() => _file = null),
            ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: AppRadius.mdAll,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18),
                    const SizedBox(width: AppSpacing.sm),
                    Text(note.title, style: theme.textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(note.body, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: _file?.name ?? '',
          onReset: () {
            resetRun();
            setState(() => _file = null);
          },
        ),
      ],
    );
  }
}
