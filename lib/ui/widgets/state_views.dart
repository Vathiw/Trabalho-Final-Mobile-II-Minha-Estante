import 'dart:io';

import 'package:flutter/material.dart';

/// Representação do estado "carregando".
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Carregando...'});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('state_loading'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(message),
      ],
    ),
  );
}

/// Representação do estado "vazio".
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.menu_book_outlined,
  });
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('state_empty'),
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// Representação do estado "erro", com ação de recuperação opcional.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('state_error'),
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('retry_button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Capa do livro: foto local (se houver), capa da Open Library ou ícone.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    this.localPath,
    this.url,
    this.width = 48,
    this.height = 72,
  });
  final String? localPath;
  final String? url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.book_outlined),
    );
    Widget image;
    if (localPath != null && File(localPath!).existsSync()) {
      image = Image.file(
        File(localPath!),
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else if (url != null) {
      image = Image.network(
        url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = placeholder;
    }
    return ClipRRect(borderRadius: BorderRadius.circular(6), child: image);
  }
}
