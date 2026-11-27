import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/failures.dart';
import '../models/book_summary.dart';
import '../models/shelf_book.dart';

/// CRUD da estante no Firestore.
///
/// Todos os documentos ficam em `users/{uid}/shelf/{bookId}` e carregam o
/// campo `ownerUid`. As regras em `firestore.rules` garantem, no servidor,
/// que cada usuário só lê e escreve na própria estante.
class ShelfRepository {
  ShelfRepository(this._db, this.uid);

  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Map<String, dynamic>> get _shelf =>
      _db.collection('users').doc(uid).collection('shelf');

  /// READ (tempo real): livros ordenados pela última atualização.
  Stream<List<ShelfBook>> watchAll() => _shelf
      .orderBy('updatedAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => ShelfBook.fromFirestore(d.id, d.data()))
            .toList(),
      );

  /// READ (um documento).
  Future<ShelfBook?> getById(String id) => _guard(() async {
    final doc = await _shelf.doc(id).get();
    final data = doc.data();
    return data == null ? null : ShelfBook.fromFirestore(doc.id, data);
  });

  /// CREATE: o id do documento é o id da obra, evitando duplicatas.
  Future<void> add(BookSummary summary) => _guard(() async {
    final ref = _shelf.doc(summary.workKey);
    final existing = await ref.get();
    if (existing.exists) {
      throw const DataFailure('Este livro já está na sua estante.');
    }
    await ref.set(ShelfBook.fromSummary(summary, uid).toFirestore());
  });

  /// UPDATE: altera status, nota e anotações.
  Future<void> update(ShelfBook book) => _guard(
    () => _shelf.doc(book.id).update({
      'status': book.status.name,
      'rating': book.rating,
      'notes': book.notes,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  /// DELETE.
  Future<void> remove(String id) => _guard(() => _shelf.doc(id).delete());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw DataFailure(switch (e.code) {
        'permission-denied' => 'Operação negada pelas regras de segurança.',
        'unavailable' => 'Firestore indisponível. Verifique a conexão.',
        'not-found' => 'Livro não encontrado.',
        _ => 'Erro ao acessar a estante (${e.code}).',
      });
    }
  }
}
