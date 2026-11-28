import 'enums.dart';
import 'local_date.dart';
import 'models.dart';

final class BrazilDatesEngine {
  final Map<int, List<AutoBrazilDate>> _cache = <int, List<AutoBrazilDate>>{};

  /// Meeus/Jones/Butcher Gregorian algorithm for Easter Sunday.
  static LocalDate calculateEasterSunday(int year) {
    if (year < LocalDate.minYear || year > LocalDate.maxYear) {
      throw RangeError.range(year, LocalDate.minYear, LocalDate.maxYear);
    }
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return LocalDate(year, month, day);
  }

  /// Finds the [occurrence]th weekday (1=Mon..7=Sun) of [month] in [year].
  static LocalDate nthWeekdayOfMonth({
    required int year,
    required int month,
    required int weekday,
    required int occurrence,
  }) {
    final firstDay = LocalDate(year, month, 1);
    final offset = (weekday - firstDay.weekday + 7) % 7;
    final day = 1 + offset + (occurrence - 1) * 7;
    return LocalDate(year, month, day);
  }

  List<AutoBrazilDate> getDatesForYear(int year) {
    return _cache.putIfAbsent(year, () => _buildYearDates(year));
  }

  List<AutoBrazilDate> getDatesInRange(
    LocalDate from,
    LocalDate to, {
    AppSettings? settings,
  }) {
    if (to < from) return const <AutoBrazilDate>[];
    final result = <AutoBrazilDate>[];
    for (var year = from.year; year <= to.year; year++) {
      for (final item in getDatesForYear(year)) {
        if (item.date < from || item.date > to) continue;
        if (settings != null && !_isCategoryEnabled(item.category, settings)) {
          continue;
        }
        result.add(item);
      }
    }
    return result;
  }

  bool _isCategoryEnabled(AutoDateCategory category, AppSettings settings) {
    return switch (category) {
      AutoDateCategory.nationalHoliday => settings.showNationalHolidays,
      AutoDateCategory.optionalPoint => settings.showOptionalPoints,
      AutoDateCategory.commemorative => settings.showCommemorativeDates,
    };
  }

  List<AutoBrazilDate> _buildYearDates(int year) {
    final easter = calculateEasterSunday(year);
    final mothersDay = nthWeekdayOfMonth(
      year: year,
      month: 5,
      weekday: DateTime.sunday,
      occurrence: 2,
    );
    final fathersDay = nthWeekdayOfMonth(
      year: year,
      month: 8,
      weekday: DateTime.sunday,
      occurrence: 2,
    );

    final dates = <AutoBrazilDate>[
      // Feriados nacionais fixos
      AutoBrazilDate(
        id: 'br:$year:confraternizacao_universal',
        title: 'Confraternização Universal',
        date: LocalDate(year, 1, 1),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:tiradentes',
        title: 'Tiradentes',
        date: LocalDate(year, 4, 21),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:dia_do_trabalho',
        title: 'Dia do Trabalho',
        date: LocalDate(year, 5, 1),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:independencia',
        title: 'Independência do Brasil',
        date: LocalDate(year, 9, 7),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:nossa_senhora_aparecida',
        title: 'Nossa Senhora Aparecida',
        date: LocalDate(year, 10, 12),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:finados',
        title: 'Finados',
        date: LocalDate(year, 11, 2),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:proclamacao_da_republica',
        title: 'Proclamação da República',
        date: LocalDate(year, 11, 15),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:consciencia_negra',
        title: 'Dia Nacional de Zumbi e da Consciência Negra',
        date: LocalDate(year, 11, 20),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:natal',
        title: 'Natal',
        date: LocalDate(year, 12, 25),
        category: AutoDateCategory.nationalHoliday,
        isMovable: false,
        description: 'Feriado nacional',
      ),

      // Moveis baseados na Pascoa
      AutoBrazilDate(
        id: 'br:$year:carnaval_segunda',
        title: 'Carnaval (Segunda-feira)',
        date: easter.addDays(-48),
        category: AutoDateCategory.optionalPoint,
        isMovable: true,
        description: 'Ponto facultativo',
      ),
      AutoBrazilDate(
        id: 'br:$year:carnaval',
        title: 'Carnaval',
        date: easter.addDays(-47),
        category: AutoDateCategory.optionalPoint,
        isMovable: true,
        description: 'Ponto facultativo',
      ),
      AutoBrazilDate(
        id: 'br:$year:quarta_de_cinzas',
        title: 'Quarta-feira de Cinzas',
        date: easter.addDays(-46),
        category: AutoDateCategory.optionalPoint,
        isMovable: true,
        description: 'Ponto facultativo',
      ),
      AutoBrazilDate(
        id: 'br:$year:sexta_feira_santa',
        title: 'Sexta-feira Santa',
        date: easter.addDays(-2),
        category: AutoDateCategory.nationalHoliday,
        isMovable: true,
        description: 'Feriado nacional',
      ),
      AutoBrazilDate(
        id: 'br:$year:pascoa',
        title: 'Páscoa',
        date: easter,
        category: AutoDateCategory.commemorative,
        isMovable: true,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:corpus_christi',
        title: 'Corpus Christi',
        date: easter.addDays(60),
        category: AutoDateCategory.optionalPoint,
        isMovable: true,
        description: 'Ponto facultativo',
      ),

      // Datas comemorativas BR
      AutoBrazilDate(
        id: 'br:$year:dia_da_mulher',
        title: 'Dia Internacional da Mulher',
        date: LocalDate(year, 3, 8),
        category: AutoDateCategory.commemorative,
        isMovable: false,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:dia_das_maes',
        title: 'Dia das Mães',
        date: mothersDay,
        category: AutoDateCategory.commemorative,
        isMovable: true,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:dia_dos_namorados',
        title: 'Dia dos Namorados',
        date: LocalDate(year, 6, 12),
        category: AutoDateCategory.commemorative,
        isMovable: false,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:dia_dos_pais',
        title: 'Dia dos Pais',
        date: fathersDay,
        category: AutoDateCategory.commemorative,
        isMovable: true,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:dia_das_criancas',
        title: 'Dia das Crianças',
        date: LocalDate(year, 10, 12),
        category: AutoDateCategory.commemorative,
        isMovable: false,
        description: 'Data comemorativa',
      ),
      AutoBrazilDate(
        id: 'br:$year:vespera_ano_novo',
        title: 'Véspera de Ano Novo',
        date: LocalDate(year, 12, 31),
        category: AutoDateCategory.commemorative,
        isMovable: false,
        description: 'Data comemorativa',
      ),
    ];

    dates.sort((a, b) {
      final dateCmp = a.date.compareTo(b.date);
      if (dateCmp != 0) return dateCmp;
      final catCmp = a.category.index.compareTo(b.category.index);
      if (catCmp != 0) return catCmp;
      return a.title.compareTo(b.title);
    });

    return List<AutoBrazilDate>.unmodifiable(dates);
  }
}
