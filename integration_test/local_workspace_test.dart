import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_pilot/catalog.dart';
import 'package:money_pilot/organizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:money_pilot/local_db.dart';
import 'package:money_pilot/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Creates an isolated local account and reopens its saved plan on device',
    (t) async {
      for (final sample in samples.keys) {
        expect(
          await rootBundle.loadString(sampleAsset(sample)),
          contains('SYNTHETIC SAMPLE'),
        );
      }
      final email = 'grantly-test-${newId()}@example.test';
      final db = LocalDb();
      addTearDown(() async {
        await db.remove({'email': email});
      });
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      Future<void> label(String s) => tap(find.text(s));
      Future<void> choice(String key, String value) =>
          tap(find.byKey(ValueKey('$key-$value')));
      await t.pumpWidget(const MoneyPilot());
      await t.pumpAndSettle();
      await label('Use a local account');
      await label('New here? Create an account');
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'Demo worker');
      await t.enterText(fields.at(1), email);
      await t.enterText(fields.at(2), 'prototype-only');
      await label('Create account');
      await choice('resident', 'Yes');
      await choice('activity', 'Employed');
      await label('Continue');
      await choice('adult', 'Yes');
      await choice('insured', 'Yes');
      await choice('children', 'No');
      await label('Continue');
      await choice('rents', 'No');
      await label('Save my profile');
      await label('Discover benefits');
      await label('View benefit');
      await label('Track this benefit');
      final restored = Workspace(
        (await LocalDb().login(email, 'prototype-only'))!,
        db,
      );
      expect(restored.profile['activity'], 'Employed');
      expect(restored.plans.containsKey('health'), true);
    },
  );
}
