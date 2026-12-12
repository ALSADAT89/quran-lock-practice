class Verse {
  final int id;
  final int surah;
  final int ayah;
  final String arabic;
  final String transliteration;
  final String translation;
  final bool isExcerpt;

  const Verse({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.arabic,
    required this.transliteration,
    required this.translation,
    this.isExcerpt = false,
  });

  factory Verse.fromJson(Map<String, dynamic> json) {
    return Verse(
      id: json['id'] as int,
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      arabic: json['arabic'] as String,
      transliteration: json['transliteration'] as String,
      translation: json['translation'] as String,
      isExcerpt: json['isExcerpt'] as bool? ?? false,
    );
  }
}
