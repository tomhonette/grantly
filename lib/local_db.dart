import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'catalog.dart';
import 'storage_native.dart'
    if (dart.library.js_interop) 'storage_web.dart'
    as storage;

class LocalDb {
  LocalDb({
    this.reader = storage.readRecords,
    this.writer = storage.writeRecords,
  });
  final Future<String?> Function() reader;
  final Future<void> Function(String) writer;
  Future<List<Json>> read() async =>
      (jsonDecode(await reader() ?? '[]') as List).cast<Json>();
  Future<void> save(Json user) async {
    final users = await read();
    final index = users.indexWhere(
      (u) => user['guest'] == true
          ? u['guest'] == true
          : u['email'] == user['email'],
    );
    if (index < 0) {
      users.add(user);
    } else {
      users[index] = user;
    }
    await writer(jsonEncode(users));
  }

  Future<Json> guest() async {
    for (final user in await read()) {
      if (user['guest'] == true) return user;
    }
    return {'guest': true};
  }

  Future<Json?> login(String email, String password) async {
    for (final user in await read()) {
      if (user['email'] == email.toLowerCase() &&
          user['passwordHash'] ==
              sha256.convert(utf8.encode(password)).toString()) {
        return user;
      }
    }
    return null;
  }

  Future<String?> signUp(String name, String email, String password) async {
    if ((await read()).any((u) => u['email'] == email.toLowerCase())) {
      return 'An account with this email already exists.';
    }
    await save({
      'name': name,
      'email': email.toLowerCase(),
      'passwordHash': sha256.convert(utf8.encode(password)).toString(),
    });
    return null;
  }

  Future<void> remove(Json user) async {
    final users = await read();
    users.removeWhere(
      (u) => user['guest'] == true
          ? u['guest'] == true
          : u['email'] == user['email'],
    );
    await writer(jsonEncode(users));
  }
}

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
List<Json> rows(Json data, String key) =>
    (data[key] as List? ?? []).cast<Json>();
String itemOrigin(Support s, String name) =>
    s.id == 'rent' && name == 'Rental contract'
    ? 'Official condition: a rental agreement. Check whether the agency asks for a copy.'
    : 'Preparation suggestion';
Json newPlan(Support s, {List ready = const []}) => {
  'status': applicationStates.first,
  'items': [
    for (final name in s.docs)
      {
        'id': '${newId()}-$name',
        'name': name,
        'origin': itemOrigin(s, name),
        'status': ready.contains(name) ? 'Ready' : 'Not started',
      },
  ],
  'history': [],
};
Json migrate(Json input) {
  final data = jsonDecode(jsonEncode(input)) as Json;
  if (data['version'] == 1) return data;
  final legacyReady = data['ready'] as List? ?? [];
  data['plans'] = <String, dynamic>{
    for (final s in supports)
      if ((data['tracked'] as List? ?? []).contains(s.title))
        s.id: newPlan(s, ready: legacyReady),
  };
  data['profile'] = {
    if (data.containsKey('student') && data['student'] == true)
      'activity': 'Studying',
    for (final key in ['insured', 'rents'])
      if (data.containsKey(key)) key: data[key] == true ? 'Yes' : 'No',
    if (data['children'] == false) 'children': 'No',
  };
  data['documents'] = [];
  data['dates'] = [];
  data['version'] = 1;
  return data;
}

class Workspace extends ChangeNotifier {
  Workspace(Json user, this.db) : data = migrate(user);
  final LocalDb db;
  Json data;
  bool busy = false;
  String? error;
  Json get profile => data['profile'];
  Json get plans => data['plans'];
  List<Json> get documents => rows(data, 'documents');
  List<Json> get dates => rows(data, 'dates');
  Future<bool> change(void Function(Json) edit) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = jsonDecode(jsonEncode(data)) as Json;
      edit(next);
      await db.save(next);
      data = next;
      return true;
    } catch (_) {
      error =
          'Could not save on this device. Check available storage and try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> track(Support s) => change((d) {
    (d['plans'] as Json).putIfAbsent(
      s.id,
      () => newPlan(s, ready: d['ready'] ?? []),
    );
  });
  Future<bool> setStage(Support s, String value) => change((d) {
    final plan = d['plans'][s.id];
    if (plan['status'] == value) return;
    plan['status'] = value;
    (plan['history'] as List).add({
      'status': value,
      'at': DateTime.now().toIso8601String(),
    });
  });
}
