import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui_state.dart';
import '../../data/models/shelf_book.dart';
import '../../data/repositories/cover_repository.dart';
import '../book/book_detail_view.dart';
import '../widgets/state_views.dart';
import 'shelf_view_model.dart';

/// Estante do usuário (dados do Firestore em tempo real).
class ShelfView extends StatelessWidget {
  const ShelfView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShelfViewModel>();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: vm.filter == null,
                onSelected: (_) => vm.setFilter(null),
              ),
              for (final s in ReadingStatus.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  key: Key('filter_${s.name}'),
                  label: Text('${s.label} (${vm.countFor(s)})'),
                  selected: vm.filter == s,
                  onSelected: (_) => vm.setFilter(s),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: switch (vm.state) {
            UiIdle() ||
            UiLoading() => const LoadingView(message: 'Carregando estante...'),
            UiEmpty(:final message) => EmptyView(message: message),
            UiError(:final message) => ErrorView(
              message: message,
              onRetry: vm.retry,
            ),
            UiSuccess(:final data) => ListView.builder(
              itemCount: data.length,
              itemBuilder: (context, i) => _ShelfTile(book: data[i]),
            ),
          },
        ),
      ],
    );
  }
}

class _ShelfTile extends StatelessWidget {
  const _ShelfTile({required this.book});
  final ShelfBook book;

  @override
  Widget build(BuildContext context) {
    final covers = context.read<CoverRepository>();
    return ListTile(
      key: Key('shelf_${book.id}'),
      leading: BookCover(
        localPath: covers.localPathFor(book.id),
        url: book.coverUrl,
      ),
      title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${book.author}\n${book.status.label}'
        '${book.rating > 0 ? ' · ${'★' * book.rating}' : ''}',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookDetailView.withDependencies(context, book.id),
        ),
      ),
    );
  }
}
