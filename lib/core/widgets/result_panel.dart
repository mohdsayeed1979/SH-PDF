import 'package:flutter/material.dart';

import '../../models/processing_status.dart';
import '../../services/files/file_output_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../utils/file_size.dart';
import 'status_views.dart';

/// "Operation Completed" panel with Open / Share / Save actions (spec §34).
class ResultPanel extends StatefulWidget {
  const ResultPanel({
    super.key,
    required this.results,
    required this.originalName,
    this.onProcessAnother,
  });

  /// One or more output files (split produces many).
  final List<ProcessingResult> results;
  final String originalName;
  final VoidCallback? onProcessAnother;

  @override
  State<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends State<ResultPanel> {
  final _output = const FileOutputService();
  bool _busy = false;

  Future<void> _guard(Future<void> Function() action, String okMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showResultSnackBar(context, message: okMessage);
    } catch (e) {
      if (mounted) {
        showResultSnackBar(
          context,
          message: e.toString().replaceFirst('AppException: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final multiple = widget.results.length > 1;
    final totalBytes = widget.results.fold<int>(
      0,
      (sum, r) => sum + r.sizeBytes,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.07),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              Text('Operation completed', style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _kv(context, 'Original file', widget.originalName),
          _kv(
            context,
            multiple ? 'Output files' : 'Output file',
            multiple
                ? '${widget.results.length} files'
                : widget.results.first.fileName,
          ),
          _kv(context, 'Total size', formatBytes(totalBytes)),
          if (widget.results.length == 1 &&
              widget.results.first.summaryLines.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final line in widget.results.first.summaryLines)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('• $line', style: theme.textTheme.bodySmall),
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (multiple)
            Column(
              children: [
                for (final r in widget.results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _FileRow(
                      result: r,
                      busy: _busy,
                      onSave: () => _guard(
                        () => _output.save(
                          fileName: r.fileName,
                          bytes: r.bytes,
                          mimeType: r.mimeType,
                        ),
                        'Saved ${r.fileName}',
                      ),
                      onShare: () => _guard(
                        () => _output.share(
                          fileName: r.fileName,
                          bytes: r.bytes,
                          mimeType: r.mimeType,
                        ),
                        'Shared ${r.fileName}',
                      ),
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _guard(
                          () => _output.open(
                            fileName: widget.results.first.fileName,
                            bytes: widget.results.first.bytes,
                            mimeType: widget.results.first.mimeType,
                          ),
                          'Opened',
                        ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Open'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _guard(
                          () => _output.share(
                            fileName: widget.results.first.fileName,
                            bytes: widget.results.first.bytes,
                            mimeType: widget.results.first.mimeType,
                          ),
                          'Shared',
                        ),
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Share'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _guard(
                          () => _output.save(
                            fileName: widget.results.first.fileName,
                            bytes: widget.results.first.bytes,
                            mimeType: widget.results.first.mimeType,
                          ),
                          'Saved',
                        ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Save'),
                ),
              ],
            ),
          if (widget.onProcessAnother != null) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: _busy ? null : widget.onProcessAnother,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Process another'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(k, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              v,
              style: theme.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.result,
    required this.onSave,
    required this.onShare,
    required this.busy,
  });

  final ProcessingResult result;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.fileName,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  formatBytes(result.sizeBytes),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: busy ? null : onShare,
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            tooltip: 'Share',
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: busy ? null : onSave,
            icon: const Icon(Icons.download_rounded, size: 18),
            tooltip: 'Save',
          ),
        ],
      ),
    );
  }
}
