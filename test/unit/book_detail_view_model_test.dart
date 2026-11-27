import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/core/ui_state.dart';
import 'package:minha_estante/data/models/book_summary.dart';
import 'package:minha_estante/data/models/shelf_book.dart';
import 'package:minha_estante/data/repositories/cover_repository.dart';
import 'package:minha_estante/data/repositories/shelf_repository.dart';
import 'package:minha_estante/data/services/cover_photo_service.dart';
import 'package:minha_estante/ui/book/book_detail_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  late ShelfRepository shelf;
  late FakeCoverPhotoService photos;
  late CoverRepository covers;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    shelf = ShelfRepository(FakeFirebaseFirestore(), 'uid-a');
    photos = FakeCoverPhotoService();
    covers = CoverRepository(
      photos,
      await SharedPreferences.getInstance(),
      'uid-a',
    );
    await shelf.add(
      const BookSummary(workKey: 'OL1W', title: 'Dom Casmurro', authors: []),
    );
  });

  Future<BookDetailViewModel> loaded() async {
    final vm = BookDetailViewModel(shelf, covers, 'OL1W');
    await vm.load();
    return vm;
  }

  test('carrega o livro e salva alterações (UPDATE)', () async {
    final vm = await loaded();
    expect(vm.state, isA<UiSuccess<ShelfBook>>());

    vm
      ..setStatus(ReadingStatus.reading)
      ..setRating(4)
      ..setNotes('Gostando muito');
    expect(await vm.save(), isNull);

    final saved = (await shelf.getById('OL1W'))!;
    expect(saved.status, ReadingStatus.reading);
    expect(saved.rating, 4);
    expect(saved.notes, 'Gostando muito');
  });

  test('livro inexistente resulta em estado vazio', () async {
    final vm = BookDetailViewModel(shelf, covers, 'NAO-EXISTE');
    await vm.load();
    expect(vm.state, isA<UiEmpty<ShelfBook>>());
  });

  test('foto tirada fica salva localmente para o livro', () async {
    final vm = await loaded();
    final feedback = await vm.takePhoto();

    expect(vm.localCoverPath, '/fake/capa.jpg');
    expect(covers.localPathFor('OL1W'), '/fake/capa.jpg');
    expect(feedback.message, contains('somente neste aparelho'));
  });

  test('permissão negada oferece a galeria como alternativa', () async {
    photos.cameraResult = const PhotoPermissionDenied(permanently: false);
    final vm = await loaded();

    final feedback = await vm.takePhoto();

    expect(feedback.offerGallery, isTrue);
    expect(feedback.offerSettings, isFalse);
    expect(vm.localCoverPath, isNull);
  });

  test('permissão negada permanentemente oferece as Configurações', () async {
    photos.cameraResult = const PhotoPermissionDenied(permanently: true);
    final vm = await loaded();

    final feedback = await vm.takePhoto();
    expect(feedback.offerSettings, isTrue);

    await vm.openSettings();
    expect(photos.settingsOpened, 1);
  });

  test('remover o livro apaga o documento e a foto local (retenção)', () async {
    final vm = await loaded();
    await vm.takePhoto();

    expect(await vm.remove(), isNull);

    expect(await shelf.getById('OL1W'), isNull);
    expect(photos.deleted, ['/fake/capa.jpg']);
    expect(covers.localPathFor('OL1W'), isNull);
  });
}
