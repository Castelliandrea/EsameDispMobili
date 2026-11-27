import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PlayerPhotosPanel extends StatefulWidget {
  const PlayerPhotosPanel({
    super.key,
    required this.seasonPlayerId,
    required this.canEdit,
  });
  final String seasonPlayerId;
  final bool canEdit;
  @override
  State<PlayerPhotosPanel> createState() => _PlayerPhotosPanelState();
}

class _PlayerPhotosPanelState extends State<PlayerPhotosPanel> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _photos = [];
  bool _loading = true, _busy = false;
  String? _error;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(minutes: 4), (_) {
      if (mounted && !_busy && !_loading) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await _client.rpc(
        'player_photo_list',
        params: {'p_context_id': widget.seasonPlayerId},
      );
      final items = (raw as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      for (final p in items) {
        p['url'] = await _client.storage
            .from('player-photos')
            .createSignedUrl(p['storage_path'] as String, 300);
      }
      if (mounted) {
        setState(() => _photos = items);
      }
    } catch (e) {
      debugPrint('Foto elenco: $e');
      if (mounted) {
        setState(
          () => _error =
              'Foto non disponibili. Riprova o controlla le policy Storage.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _upload() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );

      if (file == null) {
        return;
      }

      // La nuova API restituisce la dimensione tramite length().
      final int? fileSize = await file.length();

      if (fileSize == null) {
        throw StateError(
          'Impossibile determinare la dimensione del file. '
          'Prova a selezionare un’altra immagine.',
        );
      }

      if (fileSize <= 0 || fileSize > 5242880) {
        throw StateError('Scegli una foto non vuota di massimo 5 MiB.');
      }

      final bytes = await file.readAsBytes();

      // Verifica anche la dimensione effettiva dei dati letti.
      if (bytes.isEmpty || bytes.length > 5242880) {
        throw StateError('Scegli una foto non vuota di massimo 5 MiB.');
      }
      String? mime;
      if (bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255) {
        mime = 'image/jpeg';
      }
      if (bytes.length >= 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71 &&
          bytes[4] == 13 &&
          bytes[5] == 10 &&
          bytes[6] == 26 &&
          bytes[7] == 10) {
        mime = 'image/png';
      }
      if (bytes.length >= 12 &&
          String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
          String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
        mime = 'image/webp';
      }
      if (mime == null) {
        throw StateError('Formato non riconosciuto: usa JPEG, PNG o WebP.');
      }
      // Controllo decodifica client: non sostituisce una validazione server dei contenuti.
      final decoded = await decodeImageFromList(bytes);
      final width = decoded.width, height = decoded.height;
      decoded.dispose();
      if (width > 8000 || height > 8000) {
        throw StateError('Riduci la foto: massimo 8000 pixel per lato.');
      }
      final reservation = Map<String, dynamic>.from(
        await _client.rpc(
          'player_photo_reserve',
          params: {
            'p_context_id': widget.seasonPlayerId,
            'p_file_name': file.name,
            'p_mime': mime,
            'p_size': bytes.length,
          },
        ) as Map,
      );
      await _client.storage
          .from('player-photos')
          .uploadBinary(
            reservation['path'] as String,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: false),
          );
      await _client.rpc(
        'player_photo_finalize',
        params: {
          'p_context_id': widget.seasonPlayerId,
          'p_media_id': reservation['id'],
        },
      );
      if (mounted) {
        await _load();
      }
    } catch (e) {
      debugPrint('Caricamento foto: $e');
      if (mounted) {
        setState(
          () => _error = e is StateError ? e.message.toString() : 'Caricamento non confermato. Premi Aggiorna prima di riprovare: se la foto non compare, caricala di nuovo.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _setCurrent(Map<String, dynamic> photo) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Usare questa foto?'),
        content: const Text('La foto attuale resterà nello storico.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _client.rpc(
        'player_photo_set_current',
        params: {
          'p_context_id': widget.seasonPlayerId,
          'p_media_id': photo['id'],
        },
      );
      if (mounted) {
        await _load();
      }
    } catch (e) {
      debugPrint('Foto corrente: $e');
      if (mounted) {
        setState(
          () => _error =
              'Modifica non confermata. Premi Aggiorna per verificare.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _image(Map<String, dynamic> p, {double size = 100}) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Image.network(
      p['url'] as String,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => SizedBox(
        width: size,
        height: size,
        child: const Center(child: Icon(Icons.broken_image_outlined)),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final current = _photos.where((p) => p['is_current'] == true).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        Text('Foto e storico', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (current != null)
          Center(child: _image(current, size: 160))
        else
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: Icon(Icons.person_outline, size: 80)),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.canEdit)
              FilledButton.icon(
                onPressed: _busy || _loading ? null : _upload,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _busy ? 'Operazione in corso…' : 'Carica nuova foto',
                ),
              ),
            TextButton.icon(
              onPressed: _busy || _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Aggiorna'),
            ),
          ],
        ),
        const Text(
          'JPEG, PNG o WebP, massimo 5 MiB. Ogni caricamento conserva le foto precedenti.',
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Ultime 50 foto caricate'),
          const SizedBox(height: 8),
          SizedBox(
            height: 175,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _photos.length,
              separatorBuilder: (_, i) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final p = _photos[i];
                return SizedBox(
                  width: 125,
                  child: Column(
                    children: [
                      _image(p),
                      const SizedBox(height: 4),
                      Text(
                        p['is_current'] == true
                            ? 'Attuale'
                            : (p['created_at'] as String).split('T').first,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      if (widget.canEdit && p['is_current'] != true)
                        TextButton(
                          onPressed: _busy ? null : () => _setCurrent(p),
                          child: const Text('Usa questa'),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
