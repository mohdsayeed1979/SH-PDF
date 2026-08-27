import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/file_pick_area.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/picked_file.dart';
import '../../../models/processing_status.dart';
import '../../../models/tool.dart';
import '../tool_runner.dart';
import '../widgets/pdf_source_field.dart';
import '../widgets/run_state_area.dart';

/// Password-protect a PDF (spec §19).
class ProtectPdfScreen extends StatefulWidget {
  const ProtectPdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<ProtectPdfScreen> createState() => _ProtectPdfScreenState();
}

class _ProtectPdfScreenState extends State<ProtectPdfScreen>
    with ToolRunnerMixin {
  PdfSource? _source;
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? get _validationError {
    if (_pw.text.length < 4) return 'Use at least 4 characters.';
    if (_pw.text != _confirm.text) return 'Passwords do not match.';
    return null;
  }

  Future<void> _run() async {
    final services = ServicesScope.of(context);
    final source = _source!;
    final password = _pw.text;
    await runTool(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputName: source.file.name,
      task: (report) async {
        report(null, 'Encrypting…');
        final bytes = await services.pdf.protect(
          source.file.bytes,
          userPassword: password,
        );
        return [
          ProcessingResult(
            fileName: '${source.file.baseName}_protected.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
            summaryLines: ['AES-256 encryption applied'],
          ),
        ];
      },
    );
    _pw.clear();
    _confirm.clear();
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final err = _validationError;
    final ready = source != null && err == null && !isBusy;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.lock_rounded),
              label: const Text('Protect PDF'),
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
              title: 'Password',
              child: Column(
                children: [
                  TextField(
                    controller: _pw,
                    obscureText: _obscure,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _confirm,
                    obscureText: _obscure,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Confirm password',
                      errorText: _confirm.text.isNotEmpty ? err : null,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Your password is used only to encrypt this file. '
              'It is never stored or logged.',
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

/// Remove a known password from a PDF (spec §20). Does not crack passwords.
class UnlockPdfScreen extends StatefulWidget {
  const UnlockPdfScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<UnlockPdfScreen> createState() => _UnlockPdfScreenState();
}

class _UnlockPdfScreenState extends State<UnlockPdfScreen>
    with ToolRunnerMixin {
  PickedFile? _file;
  bool _encrypted = false;
  bool _picking = false;
  String? _pickError;
  final _pw = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final services = ServicesScope.of(context);
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final file = await services.filePicker.pickOne(extensions: ['pdf']);
      if (file == null) return;
      final encrypted = await services.pdf.isPasswordProtected(file.bytes);
      setState(() {
        _file = file;
        _encrypted = encrypted;
        if (!encrypted) {
          _pickError =
              'This PDF is not password protected — nothing to unlock.';
          _file = null;
        }
      });
    } catch (_) {
      setState(() => _pickError = 'This file could not be read.');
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
        report(null, 'Removing password…');
        try {
          final bytes = await services.pdf.unlock(
            file.bytes,
            password: _pw.text,
          );
          return [
            ProcessingResult(
              fileName: '${file.baseName}_unlocked.pdf',
              bytes: bytes,
              mimeType: 'application/pdf',
              summaryLines: ['Password removed'],
            ),
          ];
        } on IncorrectPasswordException {
          throw const AppException(
            'Incorrect password',
            code: 'incorrect_password',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _file != null && _encrypted && _pw.text.isNotEmpty && !isBusy;

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: hasResult
          ? null
          : FilledButton.icon(
              onPressed: ready ? _run : null,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Unlock PDF'),
            ),
      bottomNote: 'Only unlock PDFs you are authorised to access.',
      children: [
        if (!hasResult) ...[
          if (_file == null)
            Column(
              children: [
                FilePickArea(
                  onPick: _pick,
                  title: 'Select a protected PDF',
                  hint: 'The PDF must be password protected',
                  icon: Icons.lock_rounded,
                  busy: _picking,
                ),
                if (_pickError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _pickError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            )
          else ...[
            SelectedFileTile(
              file: _file!,
              subtitle: 'Password protected • ${_file!.readableSize}',
              onRemove: () => setState(() => _file = null),
            ),
            const SizedBox(height: AppSpacing.lg),
            ToolSection(
              title: 'Password',
              child: TextField(
                controller: _pw,
                obscureText: _obscure,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => ready ? _run() : null,
                decoration: InputDecoration(
                  labelText: 'PDF password',
                  errorText: hasFailed ? snapshot.error : null,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
        RunStateArea(
          snapshot: snapshot,
          results: results,
          originalName: _file?.name ?? '',
          onReset: () {
            resetRun();
            setState(() {
              _file = null;
              _pw.clear();
            });
          },
        ),
      ],
    );
  }
}
