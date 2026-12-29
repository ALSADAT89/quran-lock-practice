class Verse {
  final int id;
  final int surah;
  final int ayah;
  final String arabic;
  final String translation;
  final String footnotes;

  const Verse({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.arabic,
    required this.translation,
    this.footnotes = '',
  });

  factory Verse.fromJson(Map<String, dynamic> json) {
    return Verse(
      id: json['id'] as int,
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      arabic: json['arabic'] as String,
      translation: json['translation'] as String,
      footnotes: json['footnotes'] as String? ?? '',
    );
  }
}
