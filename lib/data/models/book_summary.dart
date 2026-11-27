/// Livro retornado pela busca na Open Library (serviço Web externo).
class BookSummary {
  const BookSummary({
    required this.workKey,
    required this.title,
    required this.authors,
    this.firstPublishYear,
    this.coverId,
  });

  /// Identificador da obra na Open Library, ex.: "OL45883W".
  final String workKey;
  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final int? coverId;

  String get authorsLabel =>
      authors.isEmpty ? 'Autor desconhecido' : authors.take(2).join(', ');

  /// URL da capa (tamanho médio) no serviço de capas da Open Library.
  String? get coverUrl => coverId == null
      ? null
      : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';

  /// Converte um item de `docs` da resposta de `/search.json`.
  ///
  /// Lança [FormatException] se os campos obrigatórios não existirem ou
  /// tiverem tipo inesperado — o serviço transforma isso em falha segura.
  factory BookSummary.fromOpenLibrary(Map<String, dynamic> json) {
    final key = json['key'];
    final title = json['title'];
    if (key is! String || title is! String || title.trim().isEmpty) {
      throw const FormatException('Item sem "key" ou "title" válidos');
    }
    final authors = json['author_name'];
    final year = json['first_publish_year'];
    final cover = json['cover_i'];
    return BookSummary(
      workKey: key.split('/').last,
      title: title.trim(),
      authors: authors is List
          ? authors.whereType<String>().toList()
          : const [],
      firstPublishYear: year is int ? year : null,
      coverId: cover is int ? cover : null,
    );
  }

  /// Formato usado no cache local (SharedPreferences).
  Map<String, dynamic> toCacheJson() => {
    'workKey': workKey,
    'title': title,
    'authors': authors,
    'year': firstPublishYear,
    'coverId': coverId,
  };

  factory BookSummary.fromCacheJson(Map<String, dynamic> json) => BookSummary(
    workKey: json['workKey'] as String,
    title: json['title'] as String,
    authors: (json['authors'] as List).cast<String>(),
    firstPublishYear: json['year'] as int?,
    coverId: json['coverId'] as int?,
  );
}
