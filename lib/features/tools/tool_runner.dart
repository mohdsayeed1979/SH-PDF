import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../models/processing_status.dart';
import '../../models/recent_entry.dart';
import '../../state/recent_files_notifier.dart';

/// Reporter passed to a tool task so it can push progress updates.
typedef ProgressReport = void Function(double? progress, String? message);

/// Signature of the work a tool performs. Returns one or more output files.
typedef ToolTask =
    Future<List<ProcessingResult>> Function(ProgressReport report);

/// Drop-in state for a tool screen. Manages the [ProcessingSnapshot] lifecycle
/// (idle → processing → success/failed), converts [AppException]s into safe
/// messages, and records a [RecentEntry] on success (spec §33, §34, §45).
mixin ToolRunnerMixin<T extends StatefulWidget> on State<T> {
  ProcessingSnapshot _snapshot = ProcessingSnapshot.idle;
  List<ProcessingResult> _results = const [];

  ProcessingSnapshot get snapshot => _snapshot;
  List<ProcessingResult> get results => _results;
  bool get isBusy => _snapshot.isBusy;
  bool get hasResult =>
      _snapshot.stage == ProcessingStage.success && _results.isNotEmpty;
  bool get hasFailed => _snapshot.stage == ProcessingStage.failed;

  void resetRun() {
    setState(() {
      _snapshot = ProcessingSnapshot.idle;
      _results = const [];
    });
  }

  Future<void> runTool({
    required String toolId,
    required String toolTitle,
    required String inputName,
    required ToolTask task,
  }) async {
    setState(() {
      _snapshot = const ProcessingSnapshot(
        stage: ProcessingStage.processing,
        message: 'Preparing…',
      );
      _results = const [];
    });

    void report(double? progress, String? message) {
      if (!mounted) return;
      setState(() {
        _snapshot = _snapshot.copyWith(
          stage: ProcessingStage.processing,
          progress: progress,
          message: message,
        );
      });
    }

    try {
      final output = await task(report);
      if (!mounted) return;
      setState(() {
        _results = output;
        _snapshot = const ProcessingSnapshot(
          stage: ProcessingStage.success,
          progress: 1,
        );
      });
      if (output.isNotEmpty) {
        await context.read<RecentFilesNotifier>().record(
          RecentEntry(
            toolId: toolId,
            toolTitle: toolTitle,
            inputName: inputName,
            outputName: output.length == 1
                ? output.first.fileName
                : '${output.length} files',
            outputSizeBytes: output.fold(0, (s, r) => s + r.sizeBytes),
            timestamp: DateTime.now(),
          ),
        );
      }
    } on OperationCancelledException {
      if (!mounted) return;
      setState(
        () => _snapshot = const ProcessingSnapshot(
          stage: ProcessingStage.cancelled,
        ),
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(
        () => _snapshot = ProcessingSnapshot(
          stage: ProcessingStage.failed,
          error: e.message,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _snapshot = const ProcessingSnapshot(
          stage: ProcessingStage.failed,
          error: "We couldn't complete this operation. Please try again.",
        ),
      );
    }
  }
}
