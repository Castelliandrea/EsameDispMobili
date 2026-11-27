import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestionale_calcio/features/matches/presentation/match_edit_guard.dart';

void main() {
  group('MatchEditController', () {
    late MatchEditController controller;
    late Object panelA;
    late Object panelB;

    setUp(() {
      controller = MatchEditController();
      panelA = Object();
      panelB = Object();
    });

    tearDown(() {
      controller.dispose();
    });

    test('parte senza modifiche pendenti', () {
      expect(controller.hasPending, isFalse);
      expect(controller.busyOwner, isNull);
      expect(controller.dataVersion, 0);
    });

    test('segna e rimuove una modifica pendente', () {
      controller.mark(panelA, true, 'Gol');
      expect(controller.hasPending, isTrue);

      controller.mark(panelA, false, 'Gol');
      expect(controller.hasPending, isFalse);
    });

    test('labelsExcept esclude il pannello indicato', () {
      controller.mark(panelA, true, 'Gol');
      controller.mark(panelB, true, 'Cartellini');

      expect(controller.labelsExcept(panelA), ['Cartellini']);
      expect(controller.labelsExcept(panelB), ['Gol']);
    });

    test('notifica una sola volta per più modifiche ravvicinate', () async {
      var calls = 0;
      controller.addListener(() => calls++);

      controller.mark(panelA, true, 'Gol');
      controller.mark(panelB, true, 'Cartellini');
      await Future<void>.delayed(Duration.zero);

      expect(calls, 1);
    });

    test('blocca le scritture mentre un altro salvataggio è in corso', () {
      controller.setBusy(panelA);

      expect(
        controller.writeBlockReason(panelB, 'match_goal_save'),
        contains('in corso'),
      );

      controller.setBusy(null);
      expect(controller.writeBlockReason(panelB, 'match_goal_save'), isNull);
    });

    test('blocca i cambi di stato se altri pannelli hanno bozze', () {
      controller.mark(panelA, true, 'Gol');
      controller.mark(panelB, true, 'Cartellini');

      final reason = controller.writeBlockReason(
        Object(),
        'match_game_finalize',
      );

      expect(reason, contains('Prima di cambiare lo stato della partita'));
      expect(reason, contains('Gol'));
      expect(reason, contains('Cartellini'));
    });

    test('consente al pannello proprietario di cambiare lo stato', () {
      controller.mark(panelA, true, 'Gol');

      expect(
        controller.writeBlockReason(panelA, 'match_game_finalize'),
        isNull,
      );
    });

    test('le scritture ordinarie non richiedono di salvare gli altri pannelli',
        () {
      controller.mark(panelA, true, 'Gol');

      expect(controller.writeBlockReason(panelB, 'match_goal_save'), isNull);
    });

    test('didSave aggiorna versione, ultimo autore e bozza del pannello', () {
      controller.mark(panelA, true, 'Gol');

      controller.didSave(panelA, 'match_goal_save');

      expect(controller.hasPending, isFalse);
      expect(controller.dataVersion, 1);
      expect(controller.lastWriter, same(panelA));
      expect(controller.lastMutation, 'match_goal_save');
    });
  });

  group('matchMayLeave', () {
    Future<void> pumpButton(
      WidgetTester tester,
      void Function(bool?) onResult,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  onResult(await matchMayLeave(context));
                },
                child: const Text('Prova'),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('consente di uscire se non ci sono bozze', (tester) async {
      bool? result;
      await pumpButton(tester, (value) => result = value);

      await tester.tap(find.text('Prova'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(find.text('Modifiche non salvate'), findsNothing);
    });

    testWidgets('blocca l’uscita e mostra i pannelli con bozze', (
      tester,
    ) async {
      final controller = MatchEditController();
      MatchEditRegistry.controllers.add(controller);
      addTearDown(controller.dispose);
      controller.mark(Object(), true, 'Gol');

      bool? result;
      await pumpButton(tester, (value) => result = value);

      await tester.tap(find.text('Prova'));
      await tester.pumpAndSettle();

      expect(find.text('Modifiche non salvate'), findsOneWidget);
      expect(find.textContaining('Gol'), findsOneWidget);

      await tester.tap(find.text('Ho capito'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
    });

    testWidgets('avvisa se un salvataggio è in corso', (tester) async {
      final controller = MatchEditController();
      MatchEditRegistry.controllers.add(controller);
      addTearDown(controller.dispose);
      controller.setBusy(Object());

      bool? result;
      await pumpButton(tester, (value) => result = value);

      await tester.tap(find.text('Prova'));
      await tester.pumpAndSettle();

      expect(find.text('Operazione in corso'), findsOneWidget);

      await tester.tap(find.text('Ho capito'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
    });
  });
}