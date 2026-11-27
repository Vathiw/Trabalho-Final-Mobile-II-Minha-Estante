import 'package:cloud_firestore/cloud_firestore.dart';

import 'book_summary.dart';

/// Situação de leitura de um livro na estante.
enum ReadingStatus {
  wantToRead('Quero ler'),
  reading('Lendo'),
  read('Lido');

  const ReadingStatus(this.label);
  final String label;

  static ReadingStatus fromName(Object? name) =>
      ReadingStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => ReadingStatus.wantToRead,
      );
}

/// Livro salvo na estante do usuário (documento no Firestore em
/// `users/{uid}/shelf/{id}`).
///
/// A foto da capa tirada com a câmera NÃO faz parte deste modelo: ela fica
/// apenas no aparelho (ver CoverRepository), por privacidade.
class ShelfBook {
  const ShelfBook({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.author,
    this.year,
    this.coverUrl,
    this.status = ReadingStatus.wantToRead,
    this.rating = 0,
    this.notes = '',
    this.updatedAt,
  });

  final String id;
  final String ownerUid;
  final String title;
  final String author;
  final int? year;
  final String? coverUrl;
  final ReadingStatus status;

  /// Nota de 0 (sem nota) a 5.
  final int rating;
  final String notes;
  final DateTime? updatedAt;

  /// Cria a entrada da estante a partir de um resultado da busca.
  factory ShelfBook.fromSummary(BookSummary s, String uid) => ShelfBook(
    id: s.workKey,
    ownerUid: uid,
    title: s.title,
    author: s.authorsLabel,
    year: s.firstPublishYear,
    coverUrl: s.coverUrl,
  );

  ShelfBook copyWith({ReadingStatus? status, int? rating, String? notes}) =>
      ShelfBook(
        id: id,
        ownerUid: ownerUid,
        title: title,
        author: author,
        year: year,
        coverUrl: coverUrl,
        status: status ?? this.status,
        rating: rating ?? this.rating,
        notes: notes ?? this.notes,
        updatedAt: updatedAt,
      );

  Map<String, dynamic> toFirestore() => {
    'ownerUid': ownerUid,
    'title': title,
    'author': author,
    'year': year,
    'coverUrl': coverUrl,
    'status': status.name,
    'rating': rating,
    'notes': notes,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory ShelfBook.fromFirestore(String id, Map<String, dynamic> data) {
    final ts = data['updatedAt'];
    return ShelfBook(
      id: id,
      ownerUid: data['ownerUid'] as String? ?? '',
      title: data['title'] as String? ?? '(sem título)',
      author: data['author'] as String? ?? '',
      year: data['year'] as int?,
      coverUrl: data['coverUrl'] as String?,
      status: ReadingStatus.fromName(data['status']),
      rating: (data['rating'] as num?)?.toInt() ?? 0,
      notes: data['notes'] as String? ?? '',
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
