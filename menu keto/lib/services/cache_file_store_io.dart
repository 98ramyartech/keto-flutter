import 'dart:io';

import 'package:path_provider/path_provider.dart';

class CacheFileStore {
  Directory? _dir;

  Future<void> init() async {
    try {
      _dir ??= await getApplicationDocumentsDirectory();
    } catch (_) {
      _dir = null;
    }
  }

  Future<String?> read(String name) async {
    final dir = _dir;
    if (dir == null) return null;
    final file = File('${dir.path}/$name');
    try {
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String name, String data) async {
    final dir = _dir;
    if (dir == null) return;
    final file = File('${dir.path}/$name');
    final tmp = File('${dir.path}/$name.tmp');
    try {
      await tmp.writeAsString(data, flush: true);
      await tmp.rename(file.path);
    } catch (_) {
      // Best-effort; ignore failures.
    }
  }
}
