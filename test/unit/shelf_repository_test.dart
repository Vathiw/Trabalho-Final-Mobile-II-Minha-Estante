import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/core/failures.dart';
import 'package:minha_estante/data/models/book_summary.dart';
import 'package:minha_estante/data/models/shelf_book.dart';
import 'package:minha_estante/data/repositories/shelf_repository.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ShelfRepository repo;
  const summary = BookSummary(
    workKey: 'OL1W',
    title: 'Dom Casmurro',
    authors: ['Machado de Assis'],
    firstPublishYear: 1899,
  );

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = ShelfRepository(db, 'uid-a');
  });

  test('CREATE grava em users/{uid}/shelf com ownerUid', () async {
    await repo.add(summary);

    final doc = await db.doc('users/uid-a/shelf/OL1W').get();
    expect(doc.exists, isTrue);
    expect(doc.data()!['ownerUid'], 'uid-a');
    expect(doc.data()!['status'], 'wantToRead');
  });

  test('CREATE duplicado lança DataFailure', () async {
    await repo.add(summary);
    expect(repo.add(summary), throwsA(isA<DataFailure>()));
  });

  test('READ, UPDATE e DELETE', () async {
    await repo.add(summary);

    final book = (await repo.getById('OL1W'))!;
    expect(book.title, 'Dom Casmurro');

    await repo.update(
      book.copyWith(status: ReadingStatus.read, rating: 5, notes: 'Capitu!'),
    );
    final updated = (await repo.getById('OL1W'))!;
    expect(updated.status, ReadingStatus.read);
    expect(updated.rating, 5);
    expect(updated.notes, 'Capitu!');

    await repo.remove('OL1W');
    expect(await repo.getById('OL1W'), isNull);
  });

  test('watchAll emite apenas os livros do próprio usuário', () async {
    await repo.add(summary);
    await ShelfRepository(
      db,
      'uid-b',
    ).add(const BookSummary(workKey: 'OL2W', title: 'Outro', authors: []));

    final books = await repo.watchAll().first;
    expect(books.map((b) => b.id), ['OL1W']);
  });
}
