import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/ui_state.dart';
import '../../data/models/book_summary.dart';
import '../../data/repositories/catalog_repository.dart';
import '../widgets/state_views.dart';
import 'search_view_model.dart';

/// Busca de livros na Open Library.
class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    context.read<SearchViewModel>().search(_controller.text);
  }

  Future<void> _add(BookSummary book) async {
    final message = await context.read<SearchViewModel>().addToShelf(book);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            key: const Key('search_field'),
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'Título ou autor (ex.: Machado de Assis)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                key: const Key('search_button'),
                icon: const Icon(Icons.arrow_forward),
                onPressed: _search,
              ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: switch (vm.state) {
            UiIdle() => const EmptyView(
              message:
                  'Busque livros na Open Library para adicionar à estante.',
              icon: Icons.travel_explore,
            ),
            UiLoading() => const LoadingView(message: 'Buscando livros...'),
            UiEmpty(:final message) => EmptyView(
              message: message,
              icon: Icons.search_off,
            ),
            UiError(:final message, :final canRetry) => ErrorView(
              message: message,
              onRetry: canRetry ? vm.retry : null,
            ),
            UiSuccess(:final data) => _Results(
              result: data,
              onAdd: _add,
              vm: vm,
            ),
          },
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.result, required this.onAdd, required this.vm});
  final CatalogResult result;
  final void Function(BookSummary) onAdd;
  final SearchViewModel vm;

  @override
  Widget build(BuildContext context) {
    final fromCache = result.source == DataSource.cache;
    return Column(
      children: [
        if (fromCache)
          MaterialBanner(
            key: const Key('cache_banner'),
            leading: const Icon(Icons.cloud_off),
            content: Text(
              '${result.failure?.message ?? 'Sem conexão.'} Mostrando resultados salvos em '
              '${DateFormat('dd/MM HH:mm').format(result.savedAt!)}.',
            ),
            actions: [
              TextButton(onPressed: vm.retry, child: const Text('Atualizar')),
            ],
          ),
        Expanded(
          child: ListView.separated(
            itemCount: result.books.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final book = result.books[i];
              final adding = vm.isAdding(book.workKey);
              return ListTile(
                key: Key('result_${book.workKey}'),
                leading: BookCover(url: book.coverUrl),
                title: Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    book.authorsLabel,
                    if (book.firstPublishYear != null)
                      '${book.firstPublishYear}',
                  ].join(' · '),
                ),
                trailing: adding
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        key: Key('add_${book.workKey}'),
                        tooltip: 'Adicionar à estante',
                        icon: const Icon(Icons.library_add),
                        onPressed: () => onAdd(book),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}
