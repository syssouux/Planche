import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/library.dart';
import '../app/prefs.dart';
import '../app/ui.dart';
import '../reader/reader_screen.dart';
import 'settings_screen.dart';

/// Accueil : importer, ouvrir, reprendre un livre.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<LibraryItem> _items = const [];
  String? _busy;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final items = await Library.instance.list();
    if (mounted) setState(() => _items = items);
  }

  void _message(String s) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 4)));
  }

  Future<void> _importFile() async {
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null || !mounted) return;
    setState(() => _busy = 'Import de « ${f.name} »…');
    try {
      await Library.instance.importFile(f);
    } catch (e) {
      if (mounted) _message('Import impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    await _refresh();
  }

  Future<void> _importImages() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = 'Import de ${files.length} images…');
    try {
      await Library.instance.importImages(files);
    } catch (e) {
      if (mounted) _message('Import impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    await _refresh();
  }

  Future<void> _open(LibraryItem item) async {
    await Navigator.of(context).push(instantRoute<void>(ReaderScreen(item: item)));
    await _refresh();
  }

  Future<void> _confirmDelete(LibraryItem item) async {
    final ok = await showInstantDialog<bool>(
      context,
      (ctx) => AlertDialog(
        title: Text(item.title),
        content: const Text('Supprimer ce livre de la bibliothèque ? Le fichier sera effacé de l\'appareil.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Library.instance.delete(item);
    } catch (e) {
      if (mounted) _message('Suppression impossible : $e');
    }
    await _refresh();
  }

  String _subtitle(LibraryItem item) {
    final pos = Prefs.instance.position(item.key);
    final kind = item.isDir ? 'dossier' : item.name.substring(item.name.lastIndexOf('.') + 1).toUpperCase();
    if (pos == null || pos.pages == 0) return '$kind · pas encore ouvert';
    final d = DateTime.fromMillisecondsSinceEpoch(pos.opened);
    String two(int v) => v.toString().padLeft(2, '0');
    return '$kind · page ${pos.page + 1} / ${pos.pages} · ${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vignettes', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: 'Réglages',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(instantRoute<void>(const SettingsScreen())),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ButtonRow([
                InkButton('Importer un fichier', _busy == null ? _importFile : null),
                InkButton('Importer des images', _busy == null ? _importImages : null),
              ]),
              if (_busy != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_busy!, style: const TextStyle(fontSize: 15, color: ink)),
                ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              Expanded(
                child: _items.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.only(top: 16),
                        children: [
                          const Text(
                            'Aucun livre pour l\'instant.\n\n'
                            'PDF, CBZ, CBR, EPUB d\'images ou dossier d\'images : importez-les avec '
                            'les boutons ci-dessus, ou copiez-les directement dans le dossier de '
                            'la bibliothèque :',
                            style: TextStyle(fontSize: 15, color: ink),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(Library.instance.locationHint,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: ink)),
                          const SizedBox(height: 12),
                          const Text('Les cases sont détectées automatiquement à la lecture.',
                              style: TextStyle(fontSize: 15, color: ink)),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _items.length,
                        separatorBuilder: (context, i) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final item = _items[i];
                          return Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: const BorderSide(color: ink, width: 1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: ListTile(
                              title: Text(item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: ink)),
                              subtitle: Text(_subtitle(item), style: const TextStyle(color: Colors.black54)),
                              onTap: () => _open(item),
                              onLongPress: () => _confirmDelete(item),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
