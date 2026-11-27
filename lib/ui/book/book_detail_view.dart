import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui_state.dart';
import '../../data/models/shelf_book.dart';
import '../../data/repositories/cover_repository.dart';
import '../../data/repositories/shelf_repository.dart';
import '../widgets/state_views.dart';
import 'book_detail_view_model.dart';

/// Detalhe do livro: editar status/nota/anotações, foto da capa e remoção.
class BookDetailView extends StatelessWidget {
  const BookDetailView({super.key});

  /// Cria a tela com sua ViewModel, usando os repositórios do contexto atual.
  static Widget withDependencies(BuildContext context, String bookId) {
    final shelf = context.read<ShelfRepository>();
    final covers = context.read<CoverRepository>();
    return MultiProvider(
      providers: [
        Provider.value(value: covers),
        ChangeNotifierProvider(
          create: (_) => BookDetailViewModel(shelf, covers, bookId),
        ),
      ],
      child: const BookDetailView(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookDetailViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes'),
        actions: [
          if (vm.state is UiSuccess)
            IconButton(
              key: const Key('delete_button'),
              tooltip: 'Remover da estante',
              icon: const Icon(Icons.delete_outline),
              onPressed: vm.isSaving ? null : () => _confirmDelete(context, vm),
            ),
        ],
      ),
      body: switch (vm.state) {
        UiIdle() || UiLoading() => const LoadingView(),
        UiEmpty(:final message) => EmptyView(message: message),
        UiError(:final message) => ErrorView(
          message: message,
          onRetry: vm.load,
        ),
        UiSuccess() => _Form(vm: vm),
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BookDetailViewModel vm,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover livro?'),
        content: const Text(
          'Ele sairá da sua estante e a foto local da capa será apagada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm_delete'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await vm.remove();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (error == null) {
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Livro removido da estante.')),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.vm});
  final BookDetailViewModel vm;

  Future<void> _photo(
    BuildContext context,
    Future<PhotoFeedback> Function() action,
  ) async {
    final feedback = await action();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(feedback.message),
          duration: const Duration(seconds: 6),
          action: feedback.offerSettings
              ? SnackBarAction(
                  label: 'Configurações',
                  onPressed: vm.openSettings,
                )
              : feedback.offerGallery
              ? SnackBarAction(
                  label: 'Galeria',
                  onPressed: () => _photo(context, vm.pickFromGallery),
                )
              : null,
        ),
      );
  }

  Future<void> _save(BuildContext context) async {
    final error = await vm.save();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Alterações salvas.')));
  }

  @override
  Widget build(BuildContext context) {
    final book = vm.draft!;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(
              localPath: vm.localCoverPath,
              url: book.coverUrl,
              width: 96,
              height: 144,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.title, style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text(book.author, style: text.bodyLarge),
                  if (book.year != null) Text('Publicado em ${book.year}'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              key: const Key('camera_button'),
              onPressed: () => _photo(context, vm.takePhoto),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Fotografar capa'),
            ),
            OutlinedButton.icon(
              key: const Key('gallery_button'),
              onPressed: () => _photo(context, vm.pickFromGallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Galeria'),
            ),
            if (vm.localCoverPath != null)
              TextButton.icon(
                onPressed: vm.removePhoto,
                icon: const Icon(Icons.hide_image_outlined),
                label: const Text('Remover foto'),
              ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'A foto fica apenas neste aparelho e não é enviada para a nuvem.',
            style: TextStyle(fontSize: 12),
          ),
        ),
        const Divider(height: 32),
        Text('Situação', style: text.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<ReadingStatus>(
          key: const Key('status_selector'),
          segments: [
            for (final s in ReadingStatus.values)
              ButtonSegment(value: s, label: Text(s.label), icon: null),
          ],
          selected: {book.status},
          onSelectionChanged: (s) => vm.setStatus(s.first),
        ),
        const SizedBox(height: 16),
        Text('Nota', style: text.titleMedium),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: Key('star_$i'),
                onPressed: () => vm.setRating(book.rating == i ? 0 : i),
                icon: Icon(
                  i <= book.rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: const Key('notes_field'),
          initialValue: book.notes,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Anotações',
            border: OutlineInputBorder(),
          ),
          onChanged: vm.setNotes,
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('save_button'),
          onPressed: vm.isSaving ? null : () => _save(context),
          icon: vm.isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save),
          label: const Text('Salvar'),
        ),
      ],
    );
  }
}
