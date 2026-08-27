import 'package:flutter/material.dart';

import '../../models/picked_file.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// The "Select File" drop-zone used at the top of every tool screen (spec §50).
class FilePickArea extends StatelessWidget {
  const FilePickArea({
    super.key,
    required this.onPick,
    this.title = 'Select a file',
    this.hint = 'PDF up to ~60 MB',
    this.icon = Icons.upload_file_rounded,
    this.busy = false,
  });

  final Future<void> Function() onPick;
  final String title;
  final String hint;
  final IconData icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: busy ? null : onPick,
      borderRadius: AppRadius.lgAll,
      child: DottedBorderBox(
        color: theme.colorScheme.outline,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.xxl,
            horizontal: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.brand, size: 26),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(hint, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: busy ? null : onPick,
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: const Text('Choose file'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lightweight dashed-border container (no extra dependency).
class DottedBorderBox extends StatelessWidget {
  const DottedBorderBox({super.key, required this.child, required this.color});

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(color: color),
      child: ClipRRect(borderRadius: AppRadius.lgAll, child: child),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    const radius = Radius.circular(AppRadius.lg);
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    final path = Path()..addRRect(rrect);
    const dash = 6.0;
    const gap = 5.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter old) => old.color != color;
}

/// A row describing one selected file with size + optional actions (spec §32).
class SelectedFileTile extends StatelessWidget {
  const SelectedFileTile({
    super.key,
    required this.file,
    this.subtitle,
    this.onRemove,
    this.onMoveUp,
    this.onMoveDown,
    this.leading,
    this.trailing,
  });

  final PickedFile file;
  final String? subtitle;
  final VoidCallback? onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final Widget? leading;
  final Widget? trailing;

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
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          leading ??
              Icon(
                file.isPdf
                    ? Icons.picture_as_pdf_rounded
                    : file.isImage
                    ? Icons.image_rounded
                    : Icons.insert_drive_file_rounded,
                color: AppColors.documents,
              ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  file.name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle ??
                      '${file.extension.toUpperCase()} • ${file.readableSize}',
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onMoveUp != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onMoveUp,
              icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              tooltip: 'Move up',
            ),
          if (onMoveDown != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onMoveDown,
              icon: const Icon(Icons.arrow_downward_rounded, size: 18),
              tooltip: 'Move down',
            ),
          if (trailing != null) trailing!,
          if (onRemove != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: 'Remove',
            ),
        ],
      ),
    );
  }
}
