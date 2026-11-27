import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_calcio/features/matches/data/matches_repository.dart';

void main() {
  group('matchDateValue', () {
    test('formatta la data con zeri iniziali', () {
      expect(matchDateValue(DateTime(2026, 3, 5)), '2026-03-05');
    });
  });

  group('matchDateLabel', () {
    test('converte una data valida in formato italiano', () {
      expect(matchDateLabel('2026-03-05'), '05/03/2026');
    });

    test('restituisce un trattino per valori assenti o non validi', () {
      expect(matchDateLabel(null), '—');
      expect(matchDateLabel(''), '—');
      expect(matchDateLabel('non-una-data'), '—');
    });
  });

  group('matchTimeLabel', () {
    test('mostra solo ore e minuti', () {
      expect(matchTimeLabel('15:30:00'), '15:30');
    });

    test('restituisce un trattino per orari assenti o troppo corti', () {
      expect(matchTimeLabel(null), '—');
      expect(matchTimeLabel('9:5'), '—');
    });
  });

  group('matchStatusLabel', () {
    test('traduce gli stati noti', () {
      expect(matchStatusLabel('played'), 'Giocata');
      expect(matchStatusLabel('postponed'), 'Rinviata');
      expect(matchStatusLabel('cancelled'), 'Annullata');
      expect(matchStatusLabel('scheduled'), 'Programmata');
    });

    test('usa Programmata per stati sconosciuti o assenti', () {
      expect(matchStatusLabel('altro'), 'Programmata');
      expect(matchStatusLabel(null), 'Programmata');
    });
  });

    group('matchDateTimeLabel', () {
    test('formatta data e ora in italiano', () {
      expect(matchDateTimeLabel('2026-03-05T09:07:00'), '05/03/2026 09:07');
    });

    test('restituisce un trattino per valori assenti o non validi', () {
      expect(matchDateTimeLabel(null), '—');
      expect(matchDateTimeLabel('non-una-data'), '—');
    });
  });

  group('matchChangeLabel', () {
    test('traduce le azioni note e usa un testo neutro per le altre', () {
      expect(matchChangeLabel('goal_create'), 'Gol registrato');
      expect(matchChangeLabel('score_confirm'), 'Risultato confermato');
      expect(matchChangeLabel('azione_nuova'), 'Aggiornamento');
    });
  });
}