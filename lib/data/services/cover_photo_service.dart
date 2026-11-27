import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Resultado de uma tentativa de obter a foto da capa.
sealed class PhotoResult {
  const PhotoResult();
}

class PhotoTaken extends PhotoResult {
  const PhotoTaken(this.path);
  final String path;
}

class PhotoCancelled extends PhotoResult {
  const PhotoCancelled();
}

/// Permissão de câmera negada. Se [permanently], só pode ser liberada nas
/// Configurações do sistema.
class PhotoPermissionDenied extends PhotoResult {
  const PhotoPermissionDenied({required this.permanently});
  final bool permanently;
}

class PhotoUnavailable extends PhotoResult {
  const PhotoUnavailable();
}

/// Contrato do recurso nativo (permite usar um fake nos testes).
abstract interface class CoverPhotoService {
  Future<PhotoResult> takePhoto();
  Future<PhotoResult> pickFromGallery();
  Future<bool> openSettings();
  Future<void> deleteFile(String path);
}

/// Implementação real: câmera via image_picker + controle de permissão via
/// permission_handler. A foto é reduzida e copiada para a pasta privada do app.
class DeviceCoverPhotoService implements CoverPhotoService {
  DeviceCoverPhotoService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PhotoResult> takePhoto() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return const PhotoPermissionDenied(permanently: true);
    }
    if (!status.isGranted) {
      return const PhotoPermissionDenied(permanently: false);
    }
    return _pick(ImageSource.camera);
  }

  /// Alternativa quando a câmera está negada ou indisponível.
  /// O seletor de fotos do Android não exige permissão de armazenamento.
  @override
  Future<PhotoResult> pickFromGallery() => _pick(ImageSource.gallery);

  @override
  Future<bool> openSettings() => openAppSettings();

  @override
  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<PhotoResult> _pick(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 800, // menor dado necessário: só para identificar a capa
        imageQuality: 70,
      );
      if (image == null) return const PhotoCancelled();
      final dir = await getApplicationDocumentsDirectory();
      final target =
          '${dir.path}/capa_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(image.path).copy(target);
      return PhotoTaken(target);
    } catch (_) {
      return const PhotoUnavailable();
    }
  }
}
