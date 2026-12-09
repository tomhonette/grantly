import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_pilot/catalog.dart';
import 'package:money_pilot/local_db.dart';

void main() {
  test(
    'worker, working student and uncertain profiles get distinct explanations',
    () {
      final worker = {
        'resident': 'Yes',
        'activity': 'Employed',
        'adult': 'Yes',
        'insured': 'Yes',
        'rents': 'No',
        'children': 'No',
      };
      expect(assess(supports[0], worker).fit, Fit.potential);
      expect(assess(supports[1], worker).fit, Fit.unlikely);
      expect(assess(supports[2], worker).fit, Fit.unlikely);
      final student = {
        ...worker,
        'activity': 'Working and studying',
        'rents': 'Yes',
        'home': 'Not sure',
      };
      expect(assess(supports[2], student).fit, Fit.potential);
      expect(assess(supports[1], student).fit, Fit.unknown);
      expect(
        assess(supports[1], {...student, 'home': 'Yes'}).fit,
        Fit.potential,
      );
      expect(
        assess(supports[0], {...worker, 'resident': 'No'}).fit,
        Fit.unknown,
      );
      for (final s in supports) {
        expect(assess(s, {}).fit, Fit.unknown);
        expect(assess(s, {}).reason, isNotEmpty);
      }
    },
  );
  test(
    'legacy plans migrate, saves are isolated, failed writes preserve the last state',
    () async {
      String? disk;
      var fail = false;
      final db = LocalDb(
        reader: () async => disk,
        writer: (s) async {
          if (fail) throw StateError('full');
          disk = s;
        },
      );
      await db.signUp('Demo', 'a@example.test', 'abc123');
      final record = (await db.login('A@example.test', 'abc123'))!
        ..addAll({
          'student': true,
          'insured': true,
          'tracked': ['Rent allowance', 'Healthcare allowance'],
          'ready': ['Income information'],
        });
      await db.save(record);
      final w = Workspace(record, db);
      expect(w.plans.keys, containsAll(['rent', 'health']));
      expect(rows(w.plans['rent'], 'items').last['status'], 'Ready');
      expect(w.profile['activity'], 'Studying');
      expect(await w.setStage(supports.first, 'Submitted'), true);
      final guest = Workspace(await db.guest(), db);
      await guest.track(supports[2]);
      final restored = Workspace(
        (await db.login('a@example.test', 'abc123'))!,
        db,
      );
      expect(restored.plans['health']['status'], 'Submitted');
      expect(
        rows(restored.plans['health'], 'history').single['status'],
        'Submitted',
      );
      expect(restored.plans.containsKey('study'), false);
      fail = true;
      expect(await restored.setStage(supports.first, 'Approved'), false);
      expect(restored.plans['health']['status'], 'Submitted');
      fail = false;
      await db.remove(guest.data);
      expect((jsonDecode(disk!) as List).length, 1);
    },
  );
}
