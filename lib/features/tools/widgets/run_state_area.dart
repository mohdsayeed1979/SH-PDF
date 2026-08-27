import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/result_panel.dart';
import '../../../core/widgets/status_views.dart';
import '../../../models/processing_status.dart';

/// Renders the processing / failed / success area beneath a tool's controls,
/// driven by [ToolRunnerMixin] state.
class RunStateArea extends StatelessWidget {
  const RunStateArea({
    super.key,
    required this.snapshot,
    required this.results,
    required this.originalName,
    required this.onReset,
  });

  final ProcessingSnapshot snapshot;
  final List<ProcessingResult> results;
  final String originalName;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    switch (snapshot.stage) {
      case ProcessingStage.processing:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: LoadingView(
            message: snapshot.message ?? 'Processing…',
            progress: snapshot.progress,
          ),
        );
      case ProcessingStage.failed:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: ErrorView(
            title: "We couldn't complete this",
            message: snapshot.error ?? 'Please try again.',
            onRetry: onReset,
          ),
        );
      case ProcessingStage.success:
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: ResultPanel(
            results: results,
            originalName: originalName,
            onProcessAnother: onReset,
          ),
        );
      case ProcessingStage.idle:
      case ProcessingStage.selecting:
      case ProcessingStage.cancelled:
        return const SizedBox.shrink();
    }
  }
}
