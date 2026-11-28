import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/domain/brazil_dates_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BrazilDatesEngine engine;

  setUp(() {
    engine = BrazilDatesEngine();
  });

  group('BrazilDatesEngine - Easter and movable dates', () {
    test('calculates Easter Sunday accurately across years', () {
      expect(
        BrazilDatesEngine.calculateEasterSunday(2024),
        LocalDate(2024, 3, 31),
      );
      expect(
        BrazilDatesEngine.calculateEasterSunday(2025),
        LocalDate(2025, 4, 20),
      );
      expect(
        BrazilDatesEngine.calculateEasterSunday(2026),
        LocalDate(2026, 4, 5),
      );
      expect(
        BrazilDatesEngine.calculateEasterSunday(2027),
        LocalDate(2027, 3, 28),
      );
      expect(
        BrazilDatesEngine.calculateEasterSunday(2028),
        LocalDate(2028, 4, 16),
      );
    });

    test('derives Carnaval, Cinzas, Sexta Santa and Corpus Christi for 2026',
        () {
      final dates = engine.getDatesForYear(2026);
      AutoBrazilDate byId(String id) => dates.firstWhere((d) => d.id == id);

      expect(byId('br:2026:carnaval_segunda').date, LocalDate(2026, 2, 16));
      expect(byId('br:2026:carnaval').date, LocalDate(2026, 2, 17));
      expect(byId('br:2026:quarta_de_cinzas').date, LocalDate(2026, 2, 18));
      expect(byId('br:2026:sexta_feira_santa').date, LocalDate(2026, 4, 3));
      expect(byId('br:2026:pascoa').date, LocalDate(2026, 4, 5));
      expect(byId('br:2026:corpus_christi').date, LocalDate(2026, 6, 4));

      expect(
        byId('br:2026:sexta_feira_santa').category,
        AutoDateCategory.nationalHoliday,
      );
      expect(
        byId('br:2026:carnaval').category,
        AutoDateCategory.optionalPoint,
      );
      expect(
        byId('br:2026:pascoa').category,
        AutoDateCategory.commemorative,
      );
    });

    test('calculates Dia das Maes and Dia dos Pais as 2nd Sunday of May/Aug',
        () {
      final dates = engine.getDatesForYear(2026);
      final mothers = dates.firstWhere((d) => d.id == 'br:2026:dia_das_maes');
      final fathers = dates.firstWhere((d) => d.id == 'br:2026:dia_dos_pais');

      expect(mothers.date, LocalDate(2026, 5, 10));
      expect(mothers.date.weekday, DateTime.sunday);
      expect(fathers.date, LocalDate(2026, 8, 9));
      expect(fathers.date.weekday, DateTime.sunday);
    });

    test('includes fixed national holidays including Consciencia Negra', () {
      final dates = engine.getDatesForYear(2026);
      final ids = dates.map((d) => d.id).toSet();

      expect(ids, contains('br:2026:confraternizacao_universal'));
      expect(ids, contains('br:2026:tiradentes'));
      expect(ids, contains('br:2026:dia_do_trabalho'));
      expect(ids, contains('br:2026:independencia'));
      expect(ids, contains('br:2026:nossa_senhora_aparecida'));
      expect(ids, contains('br:2026:finados'));
      expect(ids, contains('br:2026:proclamacao_da_republica'));
      expect(ids, contains('br:2026:consciencia_negra'));
      expect(ids, contains('br:2026:natal'));
    });

    test('filters categories according to AppSettings and multi-year ranges',
        () {
      const onlyNational = AppSettings(
        showNationalHolidays: true,
        showOptionalPoints: false,
        showCommemorativeDates: false,
      );
      final range = engine.getDatesInRange(
        LocalDate(2026, 12, 20),
        LocalDate(2027, 1, 5),
        settings: onlyNational,
      );

      expect(
        range.map((d) => d.id).toList(),
        <String>[
          'br:2026:natal',
          'br:2027:confraternizacao_universal',
        ],
      );
    });
  });
}
