import 'package:web/web.dart' as web;

const key = 'grantly.workspaces.v1';
Future<String?> readRecords() async => web.window.localStorage.getItem(key);
Future<void> writeRecords(String data) async =>
    web.window.localStorage.setItem(key, data);
