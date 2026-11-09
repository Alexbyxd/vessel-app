import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PreferencesService {
  final Future<Directory> Function()? documentsDirectoryProvider;

  PreferencesService({this.documentsDirectoryProvider});

  Future<File> _getPrefsFile() async {
    final dir = documentsDirectoryProvider != null
        ? await documentsDirectoryProvider!()
        : await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'settings_prefs.json'));
  }

  Future<Map<String, dynamic>> _readPrefs() async {
    try {
      final file = await _getPrefsFile();
      if (!await file.exists()) {
        return {};
      }
      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        return {};
      }
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writePrefs(Map<String, dynamic> data) async {
    final file = await _getPrefsFile();
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString(jsonEncode(data));
  }

  Future<String> getCurrencySymbol() async {
    final prefs = await _readPrefs();
    return prefs['currencySymbol'] as String? ?? 'Bs.';
  }

  Future<void> setCurrencySymbol(String symbol) async {
    final prefs = await _readPrefs();
    prefs['currencySymbol'] = symbol;
    await _writePrefs(prefs);
  }

  Future<void> clearPreferences() async {
    try {
      final file = await _getPrefsFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return PreferencesService();
});
