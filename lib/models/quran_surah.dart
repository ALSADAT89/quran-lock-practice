class QuranAyah {
  final int number;
  final String text;

  const QuranAyah({required this.number, required this.text});

  factory QuranAyah.fromJson(Map<String, dynamic> json) => QuranAyah(
        number: json['number'] as int,
        text: json['text'] as String,
      );
}

class QuranSurah {
  final int number;
  final String nameArabic;
  final List<QuranAyah> ayahs;

  const QuranSurah({
    required this.number,
    required this.nameArabic,
    required this.ayahs,
  });

  factory QuranSurah.fromJson(Map<String, dynamic> json) => QuranSurah(
        number: json['number'] as int,
        nameArabic: json['name_arabic'] as String,
        ayahs: List<QuranAyah>.unmodifiable(
          (json['ayahs'] as List<dynamic>).map(
            (ayah) => QuranAyah.fromJson(ayah as Map<String, dynamic>),
          ),
        ),
      );
}
