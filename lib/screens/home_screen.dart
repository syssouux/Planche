import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/library.dart';
import '../app/prefs.dart';
import '../app/ui.dart';
import '../l10n/l10n.dart';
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
    setState(() => _busy = context.t.importingFile(f.name));
    try {
      await Library.instance.importFile(f);
    } catch (e) {
      if (mounted) _message(context.t.importFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    await _refresh();
  }

  Future<void> _importImages() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = context.t.importingImages(files.length));
    try {
      await Library.instance.importImages(files);
    } catch (e) {
      if (mounted) _message(context.t.importFailed('$e'));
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
        content: Text(ctx.t.deleteBookQuestion),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(ctx.t.cancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(ctx.t.delete)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Library.instance.delete(item);
    } catch (e) {
      if (mounted) _message(context.t.deleteFailed('$e'));
    }
    await _refresh();
  }

  String _subtitle(LibraryItem item) {
    final t = context.t;
    final pos = Prefs.instance.position(item.key);
    final kind = item.isDir ? t.kindFolder : item.name.substring(item.name.lastIndexOf('.') + 1).toUpperCase();
    if (pos == null || pos.pages == 0) return t.notOpenedYet(kind);
    final date = MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch(pos.opened));
    return t.bookProgress(kind, pos.page + 1, pos.pages, date);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planche', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: t.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: t.settings,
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
                InkButton(t.importFile, _busy == null ? _importFile : null),
                InkButton(t.importImages, _busy == null ? _importImages : null),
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
                          Text(t.emptyLibrary, style: const TextStyle(fontSize: 15, color: ink)),
                          const SizedBox(height: 8),
                          SelectableText(Platform.isIOS ? t.locationIos : Library.instance.androidLocation,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: ink)),
                          const SizedBox(height: 12),
                          Text(t.panelsDetectedAuto, style: const TextStyle(fontSize: 15, color: ink)),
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
