import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_pilot/catalog.dart';
import 'package:money_pilot/local_db.dart';
import 'package:money_pilot/main.dart';

Future<void> tap(WidgetTester t, Finder finder) async {
  final f = finder.first;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> label(WidgetTester t, String s) => tap(t, find.text(s));
Future<void> choose(WidgetTester t, String key, String value) =>
    tap(t, find.byKey(ValueKey('$key-$value')));
Future<void> select(WidgetTester t, String field, String value) async {
  final f = find.byWidgetPredicate(
    (w) => w is InputDecorator && w.decoration.labelText == field,
  );
  await tap(t, f);
  await tap(t, find.text(value).last);
}

void main() {
  testWidgets('Local account sign in remains available', (t) async {
    await t.pumpWidget(const MoneyPilot());
    await label(t, 'Use a local account');
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });
  testWidgets(
    'Phone profile, discovery, checklist and application survive reopening',
    (t) async {
      await t.view.resetTestSize(390, 844);
      addTearDown(t.view.reset);
      String? disk;
      final db = LocalDb(
        reader: () async => disk,
        writer: (s) async => disk = s,
      );
      await t.pumpWidget(MoneyPilot(db: db));
      await label(t, 'Open my workspace');
      await label(t, 'Continue');
      expect(find.textContaining('Choose an answer'), findsOneWidget);
      await choose(t, 'resident', 'Yes');
      await choose(t, 'activity', 'Employed');
      await label(t, 'Continue');
      await choose(t, 'adult', 'Yes');
      await choose(t, 'insured', 'Yes');
      await choose(t, 'children', 'No');
      await label(t, 'Continue');
      await choose(t, 'rents', 'Yes');
      await choose(t, 'home', 'Yes');
      await label(t, 'Save my profile');
      expect(find.text('Dashboard'), findsOneWidget);
      await label(t, 'Discover benefits');
      await t.enterText(find.byType(TextField), 'zorg');
      await t.pumpAndSettle();
      expect(find.text('Healthcare allowance'), findsOneWidget);
      expect(find.text('Rent allowance'), findsNothing);
      await label(t, 'View benefit');
      await label(t, 'Track this benefit');
      await select(t, 'Application status', 'Preparing documents');
      await select(t, 'Status for Health insurance policy', 'Ready');
      await label(t, 'Add checklist item');
      await t.enterText(find.byType(TextFormField), 'Check my letter');
      await label(t, 'Save');
      await t.pageBack();
      await t.pumpAndSettle();
      await label(t, 'Plans');
      expect(find.textContaining('2 outstanding'), findsNothing);
      expect(find.textContaining('3 outstanding'), findsOneWidget);
      await label(t, 'More');
      await label(t, 'Profile');
      await label(t, 'Edit my profile');
      await choose(t, 'activity', 'Working and studying');
      await label(t, 'Continue');
      await label(t, 'Continue');
      await label(t, 'Save my profile');
      expect(
        find.textContaining('Work or study: Working and studying'),
        findsOneWidget,
      );
      await label(t, 'Sign out');
      await label(t, 'Open my workspace');
      expect(find.text('Dashboard'), findsOneWidget);
      final saved = Workspace(await db.guest(), db);
      expect(saved.profile['activity'], 'Working and studying');
      expect(saved.plans['health']['status'], 'Preparing documents');
      expect(rows(saved.plans['health'], 'items').first['status'], 'Ready');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Desktop document research task, calendar, language guide and privacy controls',
    (t) async {
      await t.view.resetTestSize(1180, 820);
      addTearDown(t.view.reset);
      String? disk;
      final db = LocalDb(
        reader: () async => disk,
        writer: (s) async => disk = s,
      );
      final seed = migrate({'guest': true})..['onboarded'] = true;
      seed['plans']['rent'] = newPlan(supports[1]);
      await db.save(seed);
      await t.pumpWidget(MoneyPilot(db: db));
      await label(t, 'Open my workspace');
      await label(t, 'Documents');
      for (final sample in samples.keys) {
        await label(t, 'Add sample document');
        await select(t, 'Sample file', sample);
        await label(t, 'Choose file');
        await select(t, 'Benefit', 'Rent allowance');
        await label(t, 'Add document');
      }
      expect(Workspace(await db.guest(), db).documents.length, 5);
      await label(t, 'Edit document');
      await t.enterText(find.byType(TextFormField), 'Demo signed contract');
      await select(t, 'Status', 'Submitted');
      await label(t, 'Save');
      final doc = Workspace(await db.guest(), db).documents.first;
      expect(doc['status'], 'Submitted');
      expect(doc['name'], 'Demo signed contract');
      expect(doc['benefit'], 'rent');
      await label(t, 'Applications');
      await label(t, 'Rent allowance');
      await label(t, 'Link library document');
      await label(t, 'Demo signed contract');
      final linked = Workspace(await db.guest(), db);
      expect(rows(linked.plans['rent'], 'items').first['status'], 'Submitted');
      await select(t, 'Status for Rental contract', 'Needs updating');
      expect(
        Workspace(await db.guest(), db).documents.first['status'],
        'Needs updating',
      );
      await t.pageBack();
      await t.pumpAndSettle();
      await label(t, 'Documents');
      await label(t, 'Remove');
      await tap(t, find.widgetWithText(FilledButton, 'Remove'));
      expect(Workspace(await db.guest(), db).documents.length, 4);
      await label(t, 'Calendar');
      await label(t, 'Add a date');
      await t.enterText(find.byType(TextFormField), 'Review notice');
      await select(t, 'Type', 'Renewal');
      await label(t, 'Choose date');
      await label(t, 'OK');
      await label(t, 'Save');
      expect(find.text('Review notice'), findsOneWidget);
      await label(t, 'Mark complete');
      expect(Workspace(await db.guest(), db).dates.single['done'], true);
      await label(t, 'Profile');
      await label(t, 'Open Dutch language guide');
      await label(t, 'Loonstrook');
      expect(
        find.textContaining('A statement from an employer'),
        findsOneWidget,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      await label(t, 'Delete local workspace');
      await label(t, 'Delete workspace');
      expect((await db.read()), isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}

extension on TestFlutterView {
  Future<void> resetTestSize(double width, double height) async {
    devicePixelRatio = 1;
    physicalSize = Size(width, height);
  }
}
