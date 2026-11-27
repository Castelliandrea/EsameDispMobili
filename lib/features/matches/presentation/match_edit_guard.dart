import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MatchEditController extends ChangeNotifier {
  final Map<Object, String> _pending = {};
  Object? busyOwner;
  bool _disposed = false, _queued = false;
  int _dataVersion = 0;
  Object? _lastWriter;
  String? _lastMutation;

  bool get hasPending => _pending.isNotEmpty;
  int get dataVersion => _dataVersion;
  Object? get lastWriter => _lastWriter;
  String? get lastMutation => _lastMutation;

  List<String> labelsExcept(Object? owner) => _pending.entries
      .where((e) => !identical(e.key, owner))
      .map((e) => e.value)
      .toSet()
      .toList();

  void mark(Object owner, bool dirty, String label) {
    if (_disposed) {
      return;
    }
    final old = _pending[owner];
    if (dirty) {
      _pending[owner] = label;
    } else {
      _pending.remove(owner);
    }
    if (old != _pending[owner]) _notify();
  }

  void setBusy(Object? owner) {
    if (_disposed) {
      return;
    }
    busyOwner = owner;
    _notify();
  }

  // Le scritture ordinarie non richiedono di salvare gli altri pannelli.
  // Chiusura, riapertura e cambio contesto richiedono invece bozze risolte.
  String? writeBlockReason(Object owner, String function) {
    if (busyOwner != null) {
      return 'Un altro salvataggio è in corso. Attendi e riprova.';
    }
    const transitions = {
      'match_game_initialize',
      'match_game_reset_empty',
      'match_game_finalize',
      'match_game_reopen',
    };
    final others = labelsExcept(owner);
    if (transitions.contains(function) && others.isNotEmpty) {
      return 'Prima di cambiare lo stato della partita, salva o scarta con '
          'Ricarica le modifiche nei pannelli: ${others.join(', ')}.';
    }
    return null;
  }

  void didSave(Object owner, String function) {
    if (_disposed) {
      return;
    }
    mark(owner, false, '');
    _lastWriter = owner;
    _lastMutation = function;
    _dataVersion++;
    _notify();
  }

  void _notify() {
    if (_queued || _disposed) {
      return;
    }
    _queued = true;
    scheduleMicrotask(() {
      _queued = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    MatchEditRegistry.controllers.remove(this);
    super.dispose();
  }
}

class MatchEditRegistry {
  static final List<MatchEditController> controllers = [];
}

class MatchEditScope extends InheritedWidget {
  const MatchEditScope({
    super.key,
    required this.controller,
    required super.child,
  });
  final MatchEditController controller;
  static MatchEditController? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MatchEditScope>()?.controller ??
      (MatchEditRegistry.controllers.isEmpty
          ? null
          : MatchEditRegistry.controllers.last);
  @override
  bool updateShouldNotify(covariant MatchEditScope oldWidget) =>
      oldWidget.controller != controller;
}

mixin MatchEditTracking<T extends StatefulWidget> on State<T> {
  MatchEditController? _trackingController;
  int _seenDataVersion = 0;
  bool get hasUnsavedMatchEdits;
  String get matchEditLabel;

  // Solo i pannelli che sanno conservare la propria bozza sovrascrivono questo hook.
  Future<void> onMatchDataChanged(String function) async {}

  void _observe() {
    final controller = _trackingController;
    if (!mounted ||
        controller == null ||
        controller.dataVersion == _seenDataVersion) {
      return;
    }
    _seenDataVersion = controller.dataVersion;
    if (identical(controller.lastWriter, this)) {
      return;
    }
    final function = controller.lastMutation;
    if (function == null) {
      return;
    }
    unawaited(
      Future<void>.sync(() => onMatchDataChanged(function))
          .catchError((Object e, StackTrace st) {
            debugPrint('Aggiornamento pannello $matchEditLabel: $e');
          }),
    );
  }

  void _sync() {
    if (!mounted) {
      return;
    }
    final controller = MatchEditScope.of(context);
    if (!identical(controller, _trackingController)) {
      _trackingController?.removeListener(_observe);
      _trackingController?.mark(this, false, matchEditLabel);
      _trackingController = controller;
      _seenDataVersion = controller?.dataVersion ?? 0;
      controller?.addListener(_observe);
    }
    controller?.mark(this, hasUnsavedMatchEdits, matchEditLabel);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _sync();
  }

  @override
  void dispose() {
    _trackingController?.removeListener(_observe);
    _trackingController?.mark(this, false, matchEditLabel);
    super.dispose();
  }
}

Future<bool> matchMayLeave(BuildContext context) async {
  final pending = MatchEditRegistry.controllers
      .expand((c) => c.labelsExcept(null))
      .toSet()
      .toList();
  final busy = MatchEditRegistry.controllers.any((c) => c.busyOwner != null);
  if (pending.isEmpty && !busy) {
    return true;
  }
  if (!context.mounted) {
    return false;
  }
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(busy ? 'Operazione in corso' : 'Modifiche non salvate'),
      content: Text(
        busy
            ? 'Attendi il termine del salvataggio prima di cambiare partita o ricaricare.'
            : 'Salva oppure scarta tramite Ricarica le modifiche nei pannelli:\n${pending.join('\n')}\n\nPoi ripeti l’operazione.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Ho capito'),
        ),
      ],
    ),
  );
  return false;
}

Future<dynamic> matchGuardedRpc(
  SupabaseClient client,
  BuildContext context,
  Object owner,
  String function, {
  Map<String, dynamic>? params,
}) async {
  final read =
      function.contains('_get') ||
      function.endsWith('_list') ||
      function.endsWith('_preview');
  if (read) {
    return client.rpc(function, params: params);
  }
  final guard = MatchEditScope.of(context);
  final problem = guard?.writeBlockReason(owner, function);
  if (problem != null) {
    throw PostgrestException(message: problem, code: '22023');
  }
  guard?.setBusy(owner);
  try {
    final result = await client.rpc(function, params: params);
    guard?.didSave(owner, function);
    return result;
  } finally {
    if (identical(guard?.busyOwner, owner)) guard?.setBusy(null);
  }
}

Future<String?> showMatchCorrectionReason(BuildContext context) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ReasonDialog(),
    );

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();
  @override
  State<_ReasonDialog> createState() => _ReasonState();
}

class _ReasonState extends State<_ReasonDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Motivo della correzione'),
    content: SizedBox(
      width: 450,
      child: Form(
        key: _form,
        child: TextFormField(
          controller: _reason,
          minLines: 2,
          maxLines: 5,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Motivo (conservato nello storico)',
          ),
          validator: (s) =>
              (s?.trim().length ?? 0) < 10 ? 'Almeno 10 caratteri' : null,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annulla'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _reason.text.trim());
          }
        },
        child: const Text('Continua'),
      ),
    ],
  );
}
