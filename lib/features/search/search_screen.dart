import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/status_views.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool_catalog.dart';
import '../../state/favorites_notifier.dart';

/// Dedicated tool search (spec §44).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesNotifier>();
    final results = _query.trim().isEmpty
        ? const []
        : ToolCatalog.search(_query);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Search tools (e.g. compress, word)…',
            border: InputBorder.none,
          ),
        ),
      ),
      body: SafeArea(
        child: _query.trim().isEmpty
            ? const EmptyState(
                icon: Icons.search_rounded,
                title: 'Find a tool',
                message: 'Type a keyword like "compress", "merge" or "word".',
              )
            : results.isEmpty
            ? const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No matches',
                message: 'Try a different keyword.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: results.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) => ToolCard(
                  tool: results[i],
                  onTap: () => context.push(Routes.tool(results[i].id)),
                  isFavorite: favorites.isFavorite(results[i].id),
                  onToggleFavorite: () => favorites.toggle(results[i].id),
                ),
              ),
      ),
    );
  }
}
