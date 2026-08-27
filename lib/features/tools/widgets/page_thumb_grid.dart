import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/status_views.dart';

/// Lazily rasterises a PDF to low-res page thumbnails and caches them. Used by
/// the delete / rotate / arrange page tools.
class PageThumbnails extends ChangeNotifier {
  PageThumbnails(this._bytes, {this.password});

  final Uint8List _bytes;
  final String? password;

  final Map<int, Uint8List> _cache = {};
  bool _loading = false;
  String? _error;
  bool _done = false;

  bool get isLoading => _loading;
  bool get isDone => _done;
  String? get error => _error;
  Uint8List? thumb(int pageNumber) => _cache[pageNumber];

  Future<void> load(BuildContext context) async {
    if (_loading || _done) return;
    _loading = true;
    notifyListeners();
    try {
      final raster = ServicesScope.of(context).raster;
      await for (final page in raster.thumbnails(_bytes, dpi: 42)) {
        _cache[page.pageNumber] = page.pngBytes;
        notifyListeners();
      }
      _done = true;
    } catch (e) {
      _error = e.toString().replaceFirst('AppException: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}

/// A single page cell with number badge, selection tick and optional rotation.
class PageThumbCell extends StatelessWidget {
  const PageThumbCell({
    super.key,
    required this.pageNumber,
    required this.image,
    this.selected = false,
    this.quarterTurns = 0,
    this.onTap,
    this.overlay,
  });

  final int pageNumber;
  final Uint8List? image;
  final bool selected;
  final int quarterTurns;
  final VoidCallback? onTap;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: selected ? 2 : 1,
          ),
          color: theme.colorScheme.surface,
        ),
        child: ClipRRect(
          borderRadius: AppRadius.mdAll,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null)
                RotatedBox(
                  quarterTurns: quarterTurns,
                  child: Image.memory(image!, fit: BoxFit.contain),
                )
              else
                const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              Positioned(
                left: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$pageNumber',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
              if (overlay != null)
                Positioned(right: 2, bottom: 2, child: overlay!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grid wrapper handling the loading / error states of [PageThumbnails].
class PageThumbGrid extends StatelessWidget {
  const PageThumbGrid({
    super.key,
    required this.thumbnails,
    required this.pageCount,
    required this.cellBuilder,
  });

  final PageThumbnails thumbnails;
  final int pageCount;
  final Widget Function(BuildContext context, int pageNumber, Uint8List? image)
  cellBuilder;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: thumbnails,
      builder: (context, _) {
        if (thumbnails.error != null) {
          return ErrorView(message: thumbnails.error!);
        }
        return GridView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 130,
            childAspectRatio: 0.74,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
          ),
          itemCount: pageCount,
          itemBuilder: (context, i) =>
              cellBuilder(context, i + 1, thumbnails.thumb(i + 1)),
        );
      },
    );
  }
}
