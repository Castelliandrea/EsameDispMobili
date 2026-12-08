import 'package:flutter/material.dart';

import 'roster_filters.dart';
import 'roster_role_groups.dart';

class RosterDesktopTable extends StatelessWidget {
  const RosterDesktopTable({
    super.key,
    required this.players,
    required this.onOpen,
  });
  final List<Map<String, dynamic>> players;
  final ValueChanged<Map<String, dynamic>> onOpen;
  String value(dynamic v) => v?.toString() ?? '—';
  String rating(dynamic v) => v is num ? v.toStringAsFixed(2) : '—';
  String percent(dynamic v) => v is num ? '${v.toStringAsFixed(1)}%' : '—';
  String foot(dynamic v) => switch (v) {
    'right' => 'Destro',
    'left' => 'Sinistro',
    'both' => 'Ambidestro',
    _ => '—',
  };
  String date(dynamic v) {
    final d = DateTime.tryParse(v?.toString() ?? '');
    return d == null
        ? '—'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  String status(dynamic v) => switch (v) {
    'active' => 'Attivo',
    'left' => 'Uscito',
    'injured' => 'Infortunato',
    'suspended' => 'Squalificato',
    'loan' => 'Prestito',
    _ => value(v),
  };
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final scheme = Theme.of(context).colorScheme;
      final rows = <DataRow>[];
      for (final group in groupRosterByPrimaryRole(players)) {
        rows.add(
          DataRow(
            key: ValueKey('department_${group.key}'),
            color: WidgetStatePropertyAll(
              scheme.secondaryContainer.withValues(alpha: 0.55),
            ),
            cells: List.generate(
              12,
              (i) => DataCell(
                i == 1
                    ? Text(
                        '${group.label} (${group.players.length})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        );
        for (final p in group.players) {
          rows.add(
            DataRow(
              key: ValueKey(p['season_player_id']),
              onSelectChanged: (_) => onOpen(p),
              cells: [
                DataCell(
                  Tooltip(
                    message:
                        p['primary_role_name']?.toString() ??
                        'Ruolo da assegnare',
                    child: SizedBox(
                      width: 110,
                      child: Text(
                        p['primary_role_code']?.toString() ?? '—',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 200,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${p['last_name']} ${p['first_name']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        PlayerRolesSummary(player: p, compact: true),
                      ],
                    ),
                  ),
                ),
                DataCell(Text(date(p['birth_date']))),
                DataCell(Text(foot(p['preferred_foot']))),
                DataCell(Text(status(p['status']))),
                DataCell(Text(value(p['appearances']))),
                DataCell(Text(value(p['goals']))),
                DataCell(Text(value(p['assists']))),
                DataCell(Text(value(p['yellow_cards']))),
                DataCell(Text(value(p['red_cards']))),
                DataCell(Text(rating(p['average_rating']))),
                DataCell(
                  Tooltip(
                    message:
                        'Presenti: ${value(p['training_present'])}; registrati: ${value(p['training_recorded'])}; previsti: ${value(p['training_eligible'])}',
                    child: Text(percent(p['training_attendance_pct'])),
                  ),
                ),
              ],
            ),
          );
        }
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: c.maxWidth),
              child: DataTable(
                showCheckboxColumn: false,
                columnSpacing: 16,
                horizontalMargin: 16,
                headingRowHeight: 36,
                dataRowMinHeight: 30,
                dataRowMaxHeight: 52,
                headingRowColor: WidgetStatePropertyAll(
                  scheme.primaryContainer.withValues(alpha: 0.45),
                ),
                headingTextStyle: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
                columns: const [
                  DataColumn(label: Text('Ruolo')),
                  DataColumn(label: Text('Giocatore')),
                  DataColumn(label: Text('Nascita')),
                  DataColumn(label: Text('Piede')),
                  DataColumn(label: Text('Stato')),
                  DataColumn(label: Text('Pres.'), numeric: true),
                  DataColumn(label: Text('Gol'), numeric: true),
                  DataColumn(label: Text('Assist'), numeric: true),
                  DataColumn(label: Text('Amm.'), numeric: true),
                  DataColumn(label: Text('Esp.'), numeric: true),
                  DataColumn(label: Text('Media voto'), numeric: true),
                  DataColumn(label: Text('% allen.'), numeric: true),
                ],
                rows: rows,
              ),
            ),
          ),
        ),
      );
    },
  );
}
