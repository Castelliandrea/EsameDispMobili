import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_calcio/features/matches/data/matches_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
const _pwStaff = String.fromEnvironment('TEST_STAFF_PASSWORD');
const _pwAssistant = String.fromEnvironment('TEST_ASSISTANT_PASSWORD');
const _pwPlayer = String.fromEnvironment('TEST_PLAYER_PASSWORD');
const _pwNoAssign = String.fromEnvironment('TEST_NOASSIGN_PASSWORD');
const _pwInactive = String.fromEnvironment('TEST_INACTIVE_PASSWORD');

final bool _configured = [
  _url,
  _key,
  _pwStaff,
  _pwAssistant,
  _pwPlayer,
  _pwNoAssign,
  _pwInactive,
].every((value) => value.isNotEmpty);

const _unknownId = '00000000-0000-4000-8000-000000000000';

Future<PostgrestException> expectDbError(
  Future<dynamic> Function() action,
) async {
  try {
    await action();
  } on PostgrestException catch (e) {
    return e;
  }
  throw TestFailure(
    'Era atteso un errore del database, ma l’operazione è riuscita.',
  );
}

Future<SupabaseClient> _login(String email, String password) async {
  final client = SupabaseClient(_url, _key);
  await client.auth.signInWithPassword(email: email, password: password);
  return client;
}

String _day(int offset) =>
    matchDateValue(DateTime.now().add(Duration(days: offset)));

void main() {
  group(
    'Regole del backend (Supabase)',
    () {
      late SupabaseClient staff;
      late SupabaseClient assistant;
      late SupabaseClient player;
      late SupabaseClient noAssign;
      late SupabaseClient inactive;
      late SupabaseClient anonymous;
      late String seasonId;
      final runId = DateTime.now().millisecondsSinceEpoch.toString();

      setUpAll(() async {
        staff = await _login('test.staff@example.com', _pwStaff);
        assistant = await _login('test.assistente@example.com', _pwAssistant);
        player = await _login('test.giocatore@example.com', _pwPlayer);
        noAssign = await _login('test.senzaincarichi@example.com', _pwNoAssign);
        inactive = await _login('test.disattivato@example.com', _pwInactive);
        anonymous = SupabaseClient(_url, _key);

        final seasons = await staff
            .from('seasons')
            .select('id')
            .eq('name', 'Stagione di prova');
        seasonId = seasons.first['id'] as String;
      });

      tearDownAll(() async {
        for (final client in [
          staff,
          assistant,
          player,
          noAssign,
          inactive,
          anonymous,
        ]) {
          await client.dispose();
        }
      });

      Map<String, dynamic> matchData({
        String opponent = 'AUTO_Avversario',
        String? date,
        bool home = true,
        String status = 'scheduled',
        int half = 45,
        int extra1 = 0,
        int extra2 = 0,
        String? competitionId,
      }) {
        return {
          'opponent_name': opponent,
          'match_date': date ?? _day(20),
          'kickoff_time': '15:00:00',
          'competition_id': competitionId,
          'is_home': home,
          'status': status,
          'half_duration_minutes': half,
          'extra_time_1': extra1,
          'extra_time_2': extra2,
          'location': '',
          'notes': '',
        };
      }

      Future<dynamic> saveMatch(
        SupabaseClient client,
        Map<String, dynamic> data, {
        String? matchId,
        String? requestId,
        String? expectedUpdatedAt,
      }) {
        return client.rpc(
          'match_save',
          params: {
            'p_season_id': seasonId,
            'p_match_id': matchId,
            'p_request_id': requestId ?? const Uuid().v4(),
            'p_expected_updated_at': expectedUpdatedAt,
            'p_data': data,
          },
        );
      }

      Future<Map<String, dynamic>> listMatches(
        SupabaseClient client, {
        int from = -60,
        int to = 100,
      }) async {
        final raw = await client.rpc(
          'matches_list',
          params: {
            'p_season_id': seasonId,
            'p_from': _day(from),
            'p_to': _day(to),
          },
        );
        return Map<String, dynamic>.from(raw as Map);
      }

      Future<Map<String, dynamic>> findMatch(
        SupabaseClient client,
        String id,
      ) async {
        final data = await listMatches(client);
        return (data['items'] as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .firstWhere((item) => item['id'] == id);
      }

      Future<List<Map<String, dynamic>>> roster(SupabaseClient client) async {
        final raw = await client.rpc(
          'roster_list_with_roles',
          params: {'p_season_id': seasonId},
        );
        return (raw as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }

      group('Accesso e RLS', () {
        test('ogni utente legge solo il proprio profilo', () async {
          for (final client in [staff, player, assistant]) {
            final rows = await client.from('profiles').select('id');
            expect(rows, hasLength(1));
            expect(rows.first['id'], client.auth.currentUser!.id);
          }
        });

        test('la tabella matches non è leggibile direttamente', () async {
          final error = await expectDbError(
            () => staff.from('matches').select('id'),
          );
          expect(error.code, '42501');
        });

        test('la tabella matches non è scrivibile direttamente', () async {
          await expectDbError(
            () => staff.from('matches').insert({
              'team_id': _unknownId,
              'season_id': seasonId,
              'match_date': _day(20),
              'opponent_name': 'AUTO_Diretta',
              'is_home': true,
              'half_duration_minutes': 45,
              'status': 'scheduled',
            }),
          );
        });

        test(
          'senza incarico, giocatore e profilo disattivato sono respinti',
          () async {
            for (final client in [noAssign, player, inactive]) {
              final error = await expectDbError(
                () => client.rpc(
                  'roster_list_with_roles',
                  params: {'p_season_id': seasonId},
                ),
              );
              expect(error.code, '42501');
            }
          },
        );

        test('un utente non autenticato è respinto', () async {
          await expectDbError(
            () => anonymous.rpc(
              'roster_list_with_roles',
              params: {'p_season_id': seasonId},
            ),
          );
        });

        test('una stagione inesistente è respinta', () async {
          final error = await expectDbError(
            () => staff.rpc(
              'roster_list_with_roles',
              params: {'p_season_id': _unknownId},
            ),
          );
          expect(error.code, '42501');
        });
      });

      group('Assistente: sola lettura', () {
        test('può leggere rosa e partite ma non gestirle', () async {
          expect(await roster(assistant), isNotEmpty);
          final data = await listMatches(assistant);
          expect(data['can_manage'], isFalse);
          expect((data['items'] as List), isNotEmpty);
        });

        test('non può creare giocatori, competizioni o partite', () async {
          final player1 = await expectDbError(
            () => assistant.rpc(
              'roster_create',
              params: {
                'p_season_id': seasonId,
                'p_first_name': 'Prova',
                'p_last_name': 'AUTO_Assistente',
              },
            ),
          );
          final competition = await expectDbError(
            () => assistant.rpc(
              'competition_create',
              params: {'p_season_id': seasonId, 'p_name': 'AUTO_Assistente'},
            ),
          );
          final match = await expectDbError(
            () => saveMatch(assistant, matchData()),
          );
          expect(player1.code, '42501');
          expect(competition.code, '42501');
          expect(match.code, '42501');
        });
      });

      group('Rosa', () {
        test('contiene i giocatori di prova con stati diversi', () async {
          final players = await roster(staff);
          expect(players.length, greaterThanOrEqualTo(18));
          expect(
            players.any(
              (p) => p['last_name'] == 'Rossi' && p['first_name'] == 'Marco',
            ),
            isTrue,
          );
          final statuses = players.map((p) => p['status']).toSet();
          expect(
            statuses,
            containsAll(['active', 'injured', 'suspended', 'loan', 'left']),
          );
        });

        test('crea un giocatore valido e lo ritrova in rosa', () async {
          final last = 'AUTO_$runId';
          final id = await staff.rpc(
            'roster_create',
            params: {
              'p_season_id': seasonId,
              'p_first_name': 'Prova',
              'p_last_name': last,
              'p_birth_date': '2005-04-10',
              'p_preferred_foot': 'left',
              'p_shirt_number': 77,
            },
          );
          expect(id, isA<String>());
          expect(
            (await roster(staff)).any((p) => p['last_name'] == last),
            isTrue,
          );
        });

        Future<PostgrestException> create({
          String first = 'Prova',
          String? last,
          String? birth,
          String? foot,
          int? number,
        }) {
          return expectDbError(
            () => staff.rpc(
              'roster_create',
              params: {
                'p_season_id': seasonId,
                'p_first_name': first,
                'p_last_name': last ?? 'AUTO_Errore_$runId',
                'p_birth_date': birth,
                'p_preferred_foot': foot,
                'p_shirt_number': number,
              },
            ),
          );
        }

        test('rifiuta nome o cognome vuoti o troppo lunghi', () async {
          expect(
            (await create(first: '   ')).message,
            contains('Nome e cognome obbligatori'),
          );
          expect(
            (await create(last: '   ')).message,
            contains('Nome e cognome obbligatori'),
          );
          expect(
            (await create(first: 'x' * 101)).message,
            contains('Nome e cognome obbligatori'),
          );
        });

        test('rifiuta data di nascita futura', () async {
          expect(
            (await create(birth: _day(2))).message,
            contains('Data di nascita futura'),
          );
        });

        test('rifiuta piede e numero maglia non validi', () async {
          expect(
            (await create(foot: 'x')).message,
            contains('Piede non valido'),
          );
          expect(
            (await create(number: 0)).message,
            contains('Numero maglia non valido'),
          );
          expect(
            (await create(number: 1000)).message,
            contains('Numero maglia non valido'),
          );
        });
      });

      group('Competizioni', () {
        test('lo stesso nome restituisce la competizione esistente', () async {
          final first = await staff.rpc(
            'competition_create',
            params: {'p_season_id': seasonId, 'p_name': 'AUTO_Coppa_$runId'},
          );
          final second = await staff.rpc(
            'competition_create',
            params: {'p_season_id': seasonId, 'p_name': 'auto_coppa_$runId'},
          );
          expect(second, first);
        });

        test('rifiuta nomi vuoti o troppo lunghi', () async {
          for (final name in ['   ', 'x' * 121]) {
            final error = await expectDbError(
              () => staff.rpc(
                'competition_create',
                params: {'p_season_id': seasonId, 'p_name': name},
              ),
            );
            expect(error.code, '22023');
          }
        });
      });

      group('Partite: elenco e dettaglio', () {
        test('elenca le partite di prova ordinate dalla più recente', () async {
          final data = await listMatches(staff);
          final items = (data['items'] as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          expect(items.length, greaterThanOrEqualTo(12));
          expect(data['can_manage'], isTrue);
          expect(data['has_more'], isFalse);

          final dates = items.map((i) => i['match_date'] as String).toList();
          final sorted = [...dates]..sort((a, b) => b.compareTo(a));
          expect(dates, sorted);

          final statuses = items.map((i) => i['status']).toSet();
          expect(
            statuses,
            containsAll(['scheduled', 'played', 'postponed', 'cancelled']),
          );

          final names = (data['competitions'] as List)
              .map((c) => (c as Map)['name'])
              .toSet();
          expect(names, containsAll(['Campionato', 'Coppa']));
        });

        test('rifiuta periodi oltre 367 giorni, accetta il limite', () async {
          final error = await expectDbError(
            () => listMatches(staff, from: -200, to: 200),
          );
          expect(error.code, '22023');
          expect(error.message, contains('Periodo massimo'));
          await listMatches(staff, from: -100, to: 266);
        });

        test('il dettaglio corrisponde alla partita dell’elenco', () async {
          final data = await listMatches(staff);
          final match = (data['items'] as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .firstWhere((i) => i['opponent_name'] == 'Atletico Nord');
          final detail = Map<String, dynamic>.from(
            await staff.rpc('match_detail', params: {'p_match_id': match['id']})
                as Map,
          );
          expect(detail['item']['opponent_name'], 'Atletico Nord');
          expect(detail['can_manage'], isTrue);

          final readOnly = Map<String, dynamic>.from(
            await assistant.rpc(
              'match_detail',
              params: {'p_match_id': match['id']},
            ) as Map,
          );
          expect(readOnly['can_manage'], isFalse);
        });
      });

      group('Partite: salvataggio', () {
        Future<PostgrestException> invalid(Map<String, dynamic> data) =>
            expectDbError(() => saveMatch(staff, data));

        test('crea una partita valida e la mostra in elenco', () async {
          final id = await saveMatch(
            staff,
            matchData(opponent: 'AUTO_Nuova_$runId'),
          ) as String;
          final item = await findMatch(staff, id);
          expect(item['opponent_name'], 'AUTO_Nuova_$runId');
          expect(item['status'], 'scheduled');
        });

        test('rifiuta avversario vuoto o troppo lungo', () async {
          expect((await invalid(matchData(opponent: '  '))).code, '22023');
          expect((await invalid(matchData(opponent: 'x' * 121))).code, '22023');
        });

        test('rifiuta ora mancante', () async {
          final data = matchData()..['kickoff_time'] = null;
          expect(
            (await invalid(data)).message,
            contains('Data, ora e casa/trasferta obbligatori'),
          );
        });

        test('rifiuta date fuori dalla stagione', () async {
          expect(
            (await invalid(matchData(date: _day(400)))).message,
            contains('Data fuori dalla stagione'),
          );
        });

        test('rifiuta stato non valido', () async {
          expect(
            (await invalid(matchData(status: 'altro'))).message,
            contains('Stato non valido'),
          );
        });

        test('rifiuta durate fuori intervallo', () async {
          for (final data in [
            matchData(half: 0),
            matchData(half: 91),
            matchData(extra1: 31),
            matchData(extra2: 31),
          ]) {
            expect(
              (await invalid(data)).message,
              contains('Tempo da 1 a 90 minuti'),
            );
          }
        });

        test('rifiuta una partita futura segnata come giocata', () async {
          expect(
            (await invalid(matchData(status: 'played'))).message,
            contains('fine teorica futura'),
          );
        });

        test('rifiuta una competizione che non è della stagione', () async {
          final error = await invalid(matchData(competitionId: _unknownId));
          expect(error.code, '42501');
        });

        test('la creazione richiede un identificativo di richiesta', () async {
          final error = await expectDbError(
            () => staff.rpc(
              'match_save',
              params: {
                'p_season_id': seasonId,
                'p_match_id': null,
                'p_request_id': null,
                'p_expected_updated_at': null,
                'p_data': matchData(),
              },
            ),
          );
          expect(error.message, contains('Identificativo richiesta'));
        });

        test('la stessa richiesta non crea duplicati', () async {
          final request = const Uuid().v4();
          final data = matchData(opponent: 'AUTO_Idempotente_$runId');
          final first = await saveMatch(staff, data, requestId: request);
          final second = await saveMatch(staff, data, requestId: request);
          expect(second, first);

          final different = await expectDbError(
            () => saveMatch(
              staff,
              matchData(opponent: 'AUTO_Diversa_$runId'),
              requestId: request,
            ),
          );
          expect(different.message, contains('Richiesta già utilizzata'));
        });

        test('una modifica con versione vecchia viene respinta', () async {
          final id = await saveMatch(
            staff,
            matchData(opponent: 'AUTO_Modifica_$runId'),
          ) as String;
          final oldVersion =
              (await findMatch(staff, id))['updated_at'] as String;

          await saveMatch(
            staff,
            matchData(opponent: 'AUTO_Modificata_$runId'),
            matchId: id,
            expectedUpdatedAt: oldVersion,
          );

          final error = await expectDbError(
            () => saveMatch(
              staff,
              matchData(opponent: 'AUTO_Terza_$runId'),
              matchId: id,
              expectedUpdatedAt: oldVersion,
            ),
          );
          expect(error.code, 'PT409');
          expect(
            (await findMatch(staff, id))['opponent_name'],
            'AUTO_Modificata_$runId',
          );
        });
      });
    },
    skip: _configured
        ? null
        : 'Configurazione mancante: usa --dart-define-from-file.',
  );
}
