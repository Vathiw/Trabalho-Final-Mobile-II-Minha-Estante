import 'package:shared_preferences/shared_preferences.dart';

import '../services/cover_photo_service.dart';

/// Guarda, apenas no aparelho, a foto da capa tirada pelo usuário.
///
/// Privacidade: a foto nunca é enviada ao Firestore. O caminho fica no
/// SharedPreferences, associado ao usuário e ao livro, e o arquivo é apagado
/// quando a foto é substituída/removida ou o livro sai da estante.
class CoverRepository {
  CoverRepository(this._photos, this._prefs, this.uid);

  final CoverPhotoService _photos;
  final SharedPreferences _prefs;
  final String uid;

  String _key(String bookId) => 'cover:$uid:$bookId';

  String? localPathFor(String bookId) => _prefs.getString(_key(bookId));

  Future<PhotoResult> takePhoto(String bookId) async =>
      _store(bookId, await _photos.takePhoto());

  Future<PhotoResult> pickFromGallery(String bookId) async =>
      _store(bookId, await _photos.pickFromGallery());

  Future<bool> openSettings() => _photos.openSettings();

  Future<void> removePhoto(String bookId) async {
    final old = localPathFor(bookId);
    if (old != null) await _photos.deleteFile(old);
    await _prefs.remove(_key(bookId));
  }

  Future<PhotoResult> _store(String bookId, PhotoResult result) async {
    if (result is PhotoTaken) {
      await removePhoto(bookId); // descarta a foto anterior
      await _prefs.setString(_key(bookId), result.path);
    }
    return result;
  }
}
