import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_calcio/features/players/presentation/roster_filters.dart';

Map<String, dynamic> player(
  String first,
  String last, {
  String? primary,
  String? secondary,
  String status = 'active',
}) {
  return {
    'first_name': first,
    'last_name': last,
    'primary_role_id': primary,
    'secondary_role_id': secondary,
    'status': status,
  };
}

void main() {
  final rossi = player('Mario', 'Rossi', primary: 'r1');
  final bianchi = player(
    'Luca',
    'Bianchi',
    secondary: 'r1',
    status: 'injured',
  );
  final verdi = player('Paolo', 'Verdi');
  final players = [rossi, bianchi, verdi];

  List<Map<String, dynamic>> run({
    String query = '',
    String role = '',
    String status = '',
  }) {
    return filterRosterPlayers(
      players: players,
      query: query,
      roleFilter: role,
      statusFilter: status,
    );
  }

  test('senza filtri restituisce tutti i giocatori', () {
    expect(run(), hasLength(3));
  });

  test('cerca per cognome o nome senza distinguere le maiuscole', () {
    expect(run(query: 'ross'), [rossi]);
    expect(run(query: 'ROSSI'), [rossi]);
    expect(run(query: 'luca'), [bianchi]);
  });

  test('ignora gli spazi ai bordi della ricerca', () {
    expect(run(query: '  verdi  '), [verdi]);
  });

  test('il filtro ruolo considera ruolo primario e secondario', () {
    expect(run(role: 'r1'), [rossi, bianchi]);
  });

  test('il filtro nessun ruolo seleziona i giocatori senza ruoli', () {
    expect(run(role: 'unassigned'), [verdi]);
  });

  test('il filtro stato seleziona solo lo stato richiesto', () {
    expect(run(status: 'injured'), [bianchi]);
  });

  test('combina ricerca, ruolo e stato', () {
    expect(run(query: 'ross', role: 'r1', status: 'active'), [rossi]);
    expect(run(query: 'ross', role: 'r1', status: 'injured'), isEmpty);
  });

  test('restituisce una lista vuota se nessuno corrisponde', () {
    expect(run(query: 'inesistente'), isEmpty);
  });
}