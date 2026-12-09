@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:money_pilot/catalog.dart';
import 'package:money_pilot/local_db.dart';

void main() {
  test(
    'Browser local storage restores an account and saved checklist',
    () async {
      final db = LocalDb(), email = 'web-test-${newId()}@example.test';
      addTearDown(() => db.remove({'email': email}));
      expect(await db.signUp('Test', email, 'demo123'), null);
      final w = Workspace((await db.login(email, 'demo123'))!, db);
      await w.track(supports[1]);
      await w.change(
        (d) => rows(d['plans']['rent'], 'items').first['status'] = 'Ready',
      );
      final restored = Workspace(
        (await LocalDb().login(email, 'demo123'))!,
        LocalDb(),
      );
      expect(rows(restored.plans['rent'], 'items').first['status'], 'Ready');
    },
  );
}
