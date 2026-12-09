import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<File> get _file async => File(
  '${(await getApplicationDocumentsDirectory()).path}/money_pilot_users.json',
);
Future<String?> readRecords() async {
  final file = await _file;
  return await file.exists() ? file.readAsString() : null;
}

Future<void> writeRecords(String data) async {
  final file = await _file;
  final staged = File('${file.path}.tmp');
  await staged.writeAsString(data, flush: true);
  await staged.rename(file.path);
}
