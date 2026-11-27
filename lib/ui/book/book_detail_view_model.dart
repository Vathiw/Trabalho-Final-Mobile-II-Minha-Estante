import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import '../../core/ui_state.dart';
import '../../data/models/shelf_book.dart';
import '../../data/repositories/cover_repository.dart';
import '../../data/repositories/shelf_repository.dart';
import '../../data/services/cover_photo_service.dart';

/// Retorno das ações de foto para a View (mensagem + se deve oferecer
/// o atalho para as Configurações do sistema).
class PhotoFeedback {
  const PhotoFeedback(
    this.message, {
    this.offerSettings = false,
    this.offerGallery = false,
  });
  final String message;
  final bool offerSettings;
  final bool offerGallery;
}

/// Detalhe/edição de um livro da estante + foto da capa (recurso nativo).
class BookDetailViewModel extends ChangeNotifier {
  BookDetailViewModel(this._shelf, this._covers, this.bookId) {
    load();
  }

  final ShelfRepository _shelf;
  final CoverRepository _covers;
  final String bookId;

  UiState<ShelfBook> _state = const UiLoading();
  ShelfBook? _draft;
  bool _saving = false;
  String? _localCover;

  UiState<ShelfBook> get state => _state;
  ShelfBook? get draft => _draft;
  bool get isSaving => _saving;
  String? get localCoverPath => _localCover;

  Future<void> load() async {
    _state = const UiLoading();
    notifyListeners();
    try {
      final book = await _shelf.getById(bookId);
      if (book == null) {
        _state = const UiEmpty('Este livro não está mais na estante.');
      } else {
        _draft = book;
        _localCover = _covers.localPathFor(bookId);
        _state = UiSuccess(book);
      }
    } on AppFailure catch (f) {
      _state = UiError(f.message);
    }
    notifyListeners();
  }

  void setStatus(ReadingStatus status) =>
      _edit(_draft?.copyWith(status: status));
  void setRating(int rating) => _edit(_draft?.copyWith(rating: rating));
  void setNotes(String notes) => _draft = _draft?.copyWith(notes: notes);

  /// UPDATE no Firestore. Devolve null em caso de sucesso ou a mensagem de erro.
  Future<String?> save() => _busy(() => _shelf.update(_draft!));

  /// DELETE no Firestore + descarte da foto local.
  Future<String?> remove() => _busy(() async {
    await _shelf.remove(bookId);
    await _covers.removePhoto(bookId);
  });

  Future<PhotoFeedback> takePhoto() async =>
      _handle(await _covers.takePhoto(bookId));

  Future<PhotoFeedback> pickFromGallery() async =>
      _handle(await _covers.pickFromGallery(bookId));

  Future<void> openSettings() => _covers.openSettings();

  Future<void> removePhoto() async {
    await _covers.removePhoto(bookId);
    _localCover = null;
    notifyListeners();
  }

  PhotoFeedback _handle(PhotoResult result) {
    switch (result) {
      case PhotoTaken(:final path):
        _localCover = path;
        notifyListeners();
        return const PhotoFeedback(
          'Foto da capa salva somente neste aparelho.',
        );
      case PhotoCancelled():
        return const PhotoFeedback('Nenhuma foto selecionada.');
      case PhotoPermissionDenied(:final permanently):
        return PhotoFeedback(
          permanently
              ? 'Câmera bloqueada. Libere nas Configurações ou escolha da galeria.'
              : 'Permissão de câmera negada. Você pode escolher uma foto da galeria.',
          offerSettings: permanently,
          offerGallery: true,
        );
      case PhotoUnavailable():
        return const PhotoFeedback(
          'Câmera indisponível neste aparelho. Use a galeria.',
          offerGallery: true,
        );
    }
  }

  void _edit(ShelfBook? updated) {
    if (updated == null) return;
    _draft = updated;
    notifyListeners();
  }

  Future<String?> _busy(Future<void> Function() action) async {
    _saving = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on AppFailure catch (f) {
      return f.message;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
