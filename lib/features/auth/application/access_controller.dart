import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AccessController extends ChangeNotifier {
  AccessController(this.client) {
    _subscription = client.auth.onAuthStateChange.listen(
      (event) {
        final uid = event.session?.user.id;
        if (uid != _uid) {
          unawaited(reload());
        }
      },
      onError: (Object _) {
        error = 'Sessione non disponibile. Riprova.';
        notifyListeners();
      },
    );
    unawaited(reload());
  }

  final SupabaseClient client;
  late final StreamSubscription<AuthState> _subscription;
  bool loading = true;
  String? error;
  String? _uid;
  int _generation = 0;
  bool _disposed = false;
  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> memberships = [];
  List<Map<String, dynamic>> teams = [];
  List<Map<String, dynamic>> squads = [];
  List<Map<String, dynamic>> seasons = [];
  List<Map<String, dynamic>> assignments = [];
  String? teamId;
  String? squadId;
  String? seasonId;

  bool get signedIn => client.auth.currentSession != null;
  bool get ready => !loading && error == null && profile != null;
  Map<String, dynamic>? get membership => find(memberships, 'team_id', teamId);
  String? get organizationRole => membership?['organization_role'] as String?;
  bool get isClubManager =>
      ['club_admin', 'technical_director'].contains(organizationRole);
  bool get isPlayer => organizationRole == 'player';
  bool get isCoach {
    if (isClubManager) return true;
    return assignments.any(
      (a) => a['season_id'] == seasonId && a['team_id'] == teamId,
    );
  }

  bool get hasContext =>
      ready &&
      teamId != null &&
      squadId != null &&
      seasonId != null &&
      (isCoach || isPlayer);
  String get homePath => isCoach ? '/coach' : '/player';

  static Map<String, dynamic>? find(
    List<Map<String, dynamic>> rows,
    String key,
    dynamic value,
  ) {
    if (value == null) return null;
    for (final row in rows) {
      if (row[key] == value) return row;
    }
    return null;
  }

  static List<Map<String, dynamic>> rows(dynamic data) =>
      (data as List).map((x) => Map<String, dynamic>.from(x as Map)).toList();

  bool _membershipActive(Map<String, dynamic> m) {
    final now = DateTime.now().toUtc();
    final start = DateTime.tryParse(m['joined_at']?.toString() ?? '');
    final end = DateTime.tryParse(m['left_at']?.toString() ?? '');
    return m['is_active'] == true &&
        (start == null || !start.isAfter(now)) &&
        (end == null || end.isAfter(now));
  }

  bool _assignmentActive(Map<String, dynamic> a) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final start = a['starts_on'] as String?;
    final end = a['ends_on'] as String?;
    return a['is_active'] == true &&
        (start == null || start.compareTo(today) <= 0) &&
        (end == null || end.compareTo(today) >= 0);
  }

  Future<void> reload() async {
    final ticket = ++_generation;
    _uid = client.auth.currentUser?.id;
    final uid = _uid;
    loading = true;
    error = null;
    profile = null;
    memberships = [];
    teams = [];
    squads = [];
    seasons = [];
    assignments = [];
    teamId = null;
    squadId = null;
    seasonId = null;
    notifyListeners();
    try {
      if (uid != null) {
        final p = await client
            .from('profiles')
            .select('id, full_name, is_active')
            .eq('id', uid)
            .maybeSingle();
        if (_disposed || ticket != _generation) return;
        if (p == null || p['is_active'] != true) {
          throw StateError(
            'Profilo applicativo assente o disattivato. Contatta il responsabile.',
          );
        }
        final m = rows(
          await client.from('team_memberships').select().eq('profile_id', uid),
        );
        if (_disposed || ticket != _generation) return;
        final active = m.where(_membershipActive).toList();
        final ids = active.map((e) => e['team_id'] as String).toList();
        var t = <Map<String, dynamic>>[];
        var q = <Map<String, dynamic>>[];
        var s = <Map<String, dynamic>>[];
        var a = <Map<String, dynamic>>[];
        if (ids.isNotEmpty) {
          t = rows(
            await client
                .from('teams')
                .select('id, name')
                .inFilter('id', ids)
                .order('name'),
          );
          q = rows(
            await client
                .from('squads')
                .select('id, team_id, name, is_active')
                .inFilter('team_id', ids)
                .order('name'),
          );
          s = rows(
            await client
                .from('seasons')
                .select('id, team_id, squad_id, name, is_active')
                .inFilter('team_id', ids)
                .order('name', ascending: false),
          );
          a = rows(
            await client
                .from('staff_assignments')
                .select()
                .inFilter(
                  'membership_id',
                  active.map((e) => e['id'] as String).toList(),
                ),
          );
        }
        if (_disposed || ticket != _generation) return;
        profile = Map<String, dynamic>.from(p);
        memberships = active;
        teams = t;
        squads = q;
        seasons = s;
        assignments = a.where(_assignmentActive).toList();
      }
    } catch (e) {
      if (_disposed || ticket != _generation) return;
      error = e is StateError ? e.message.toString() : 'Impossibile caricare il profilo e gli incarichi. Controlla connessione e policy RLS.';
      debugPrint('Caricamento accesso: $e');
    } finally {
      if (!_disposed && ticket == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  List<Map<String, dynamic>> get availableSquads => squads.where((q) {
    if (q['team_id'] != teamId) return false;
    if (isClubManager || isPlayer) return true;
    return seasons.any(
      (s) =>
          s['squad_id'] == q['id'] &&
          assignments.any((a) => a['season_id'] == s['id']),
    );
  }).toList();

  List<Map<String, dynamic>> get availableSeasons => seasons.where((s) {
    if (s['team_id'] != teamId || s['squad_id'] != squadId) return false;
    return isClubManager ||
        isPlayer ||
        assignments.any((a) => a['season_id'] == s['id']);
  }).toList();

  void selectTeam(String? id) {
    teamId = teams.any((t) => t['id'] == id) ? id : null;
    squadId = null;
    seasonId = null;
    notifyListeners();
  }

  void selectSquad(String? id) {
    squadId = availableSquads.any((q) => q['id'] == id) ? id : null;
    seasonId = null;
    notifyListeners();
  }

  void selectSeason(String? id) {
    seasonId = availableSeasons.any((s) => s['id'] == id) ? id : null;
    notifyListeners();
  }

  Future<void> logout() async {
    await client.auth.signOut();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
