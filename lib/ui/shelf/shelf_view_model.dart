import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/ui_state.dart';
import '../../data/models/shelf_book.dart';
import '../../data/repositories/shelf_repository.dart';

/// Lista da estante em tempo real, com filtro por status.
class ShelfViewModel extends ChangeNotifier {
  ShelfViewModel(this._repository) {
    _subscribe();
  }

  final ShelfRepository _repository;
  StreamSubscription<List<ShelfBook>>? _sub;

  List<ShelfBook> _all = const [];
  ReadingStatus? _filter;
  UiState<List<ShelfBook>> _state = const UiLoading();

  UiState<List<ShelfBook>> get state => _state;
  ReadingStatus? get filter => _filter;
  int countFor(ReadingStatus status) =>
      _all.where((b) => b.status == status).length;

  void setFilter(ReadingStatus? status) {
    _filter = status;
    _publish();
  }

  void retry() {
    _state = const UiLoading();
    notifyListeners();
    _subscribe();
  }

  void _subscribe() {
    _sub?.cancel();
    _sub = _repository.watchAll().listen(
      (books) {
        _all = books;
        _publish();
      },
      onError: (Object _) {
        _state = const UiError('Não foi possível carregar a estante.');
        notifyListeners();
      },
    );
  }

  void _publish() {
    final visible = _filter == null
        ? _all
        : _all.where((b) => b.status == _filter).toList();
    if (visible.isEmpty) {
      _state = UiEmpty(
        _filter == null
            ? 'Sua estante está vazia. Busque um livro para começar.'
            : 'Nenhum livro em "${_filter!.label}".',
      );
    } else {
      _state = UiSuccess(visible);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
