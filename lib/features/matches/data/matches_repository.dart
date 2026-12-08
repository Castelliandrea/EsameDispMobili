import 'package:supabase_flutter/supabase_flutter.dart';

String matchDateValue(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String matchDateLabel(dynamic raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '');
  return d == null
      ? '—'
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

String matchTimeLabel(dynamic raw) {
  final s = raw?.toString() ?? '';
  return s.length < 5 ? '—' : s.substring(0, 5);
}

String matchStatusLabel(dynamic s) => switch (s) {
  'played' => 'Giocata',
  'postponed' => 'Rinviata',
  'cancelled' => 'Annullata',
  _ => 'Programmata',
};
String? matchResultLabel(dynamic status, Map<String, dynamic>? score) {
  if (status == 'scheduled') return 'Da giocare';
  if (status == 'postponed' || status == 'cancelled') return null;
  final own = score?['own_goals'];
  final opp = score?['opponent_goals'];
  if (own == null || opp == null) return 'Risultato da confermare';
  final text = '$own — $opp';
  return score?['final'] == true ? text : '$text (provvisorio)';
}

class MatchesRepository {
  final _client = Supabase.instance.client;
  Future<Map<String, dynamic>> list(
    String season,
    DateTime from,
    DateTime to,
  ) async => Map<String, dynamic>.from(
    await _client.rpc(
      'matches_list',
      params: {
        'p_season_id': season,
        'p_from': matchDateValue(from),
        'p_to': matchDateValue(to),
      },
    ) as Map,
  );
  Future<Map<String, dynamic>> detail(String id) async =>
      Map<String, dynamic>.from(
        await _client.rpc('match_detail', params: {'p_match_id': id}) as Map,
      );
  Future<void> competition(String season, String name) async {
    await _client.rpc(
      'competition_create',
      params: {'p_season_id': season, 'p_name': name},
    );
  }

  Future<void> save(Map<String, dynamic> params) async {
    await _client.rpc('match_save', params: params);
  }

  Future<Map<String, Map<String, dynamic>>> scores(
    String season,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final raw = await _client.rpc(
        'matches_scores',
        params: {
          'p_season_id': season,
          'p_from': matchDateValue(from),
          'p_to': matchDateValue(to),
        },
      );
      return (raw as Map).map(
        (k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, dynamic>?> score(String id) async {
    try {
      final raw = await _client.rpc('match_score', params: {'p_match_id': id});
      return raw == null ? null : Map<String, dynamic>.from(raw as Map);
    } catch (_) {
      return null;
    }
  }
}

String matchDateTimeLabel(dynamic raw) {
  final value = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
  if (value == null) {
    return '—';
  }
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year} '
      '${two(value.hour)}:${two(value.minute)}';
}

String matchChangeLabel(dynamic action) => switch (action) {
  'initialize' => 'Consuntivo avviato',
  'reset_empty' => 'Ritorno alla preparazione',
  'goal_create' => 'Gol registrato',
  'goal_update' => 'Gol modificato',
  'goal_archive' => 'Gol rimosso',
  'card_create' => 'Cartellino registrato',
  'card_update' => 'Cartellino modificato',
  'card_archive' => 'Cartellino rimosso',
  'card_classify_second_yellow' => 'Seconda ammonizione classificata',
  'duration_update' => 'Recuperi modificati',
  'substitutions_save' => 'Sostituzioni salvate',
  'timeline_order_save' => 'Ordine eventi confermato',
  'score_confirm' => 'Risultato confermato',
  'game_finalize' => 'Partita finalizzata',
  'game_reopen' => 'Consuntivo riaperto',
  'starting_lineup_correct' => 'Formazione iniziale corretta',
  'tactical_plan_correct' => 'Piano tattico corretto',
  'tactical_plan_correct_reset' => 'Correzione del piano annullata',
  _ => 'Aggiornamento',
};
