import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/application/access_controller.dart';

final accessControllerProvider = Provider<AccessController>((ref) {
  final controller = AccessController(Supabase.instance.client);
  ref.onDispose(controller.dispose);
  return controller;
});

// Profilo senza campi legacy di autorizzazione.
final currentProfileProvider = StreamProvider<Map<String, dynamic>?>((
  ref,
) async* {
  final controller = ref.watch(accessControllerProvider);
  // La UI operativa usa ListenableBuilder per gli aggiornamenti immediati.
  yield controller.profile;
  yield* Stream<Map<String, dynamic>?>.multi((sink) {
    void listener() => sink.add(controller.profile);
    controller.addListener(listener);
    sink.onCancel = () => controller.removeListener(listener);
  });
});
