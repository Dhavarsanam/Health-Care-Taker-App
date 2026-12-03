// End-to-end check of every CareNest feature on a real device/emulator.
// Run: flutter test integration_test/app_test.dart -d <device>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:project8/data/database.dart';
import 'package:project8/data/models.dart';
import 'package:project8/data/store.dart';
import 'package:project8/main.dart' as app;
import 'package:project8/screens/home_shell.dart';
import 'package:project8/widgets/common.dart';

const tag = 'ZZTest'; // prefix for everything this test creates
const only = String.fromEnvironment('ONLY');

Future<void> wait(WidgetTester t, [int ms = 800]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Finder inSheet(Finder f) => find.descendant(of: find.byType(BottomSheet), matching: f);

Finder get vertical => find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    skipOffstage: true);

Future<void> toTop(WidgetTester t) async {
  for (var i = 0; i < 4 && vertical.evaluate().isNotEmpty; i++) {
    await t.fling(vertical.first, const Offset(0, 1500), 4000, warnIfMissed: false);
    await wait(t, 400);
  }
}

Future<void> tapIt(WidgetTester t, Finder f, {int ms = 800}) async {
  if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) {
    FocusManager.instance.primaryFocus!.unfocus(); // close keyboard first
    await wait(t, 600);
  }
  if (f.evaluate().isEmpty) {
    await toTop(t);
    if (f.evaluate().isEmpty) {
      await t.scrollUntilVisible(f, 250, scrollable: vertical.first, maxScrolls: 40);
    }
  }
  await t.ensureVisible(f.first);
  await wait(t, 300);
  await t.tap(f.first, warnIfMissed: false);
  await wait(t, ms);
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(f, 250, scrollable: vertical.first, maxScrolls: 40);
  }
  await t.ensureVisible(f.first);
  await wait(t, 300);
}

Future<void> fill(WidgetTester t, int index, String text) async {
  final f = inSheet(find.byType(TextField)).at(index);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await wait(t, 200);
}

Future<void> tab(WidgetTester t, int i) async {
  t.state<HomeShellState>(find.byType(HomeShell)).go(i);
  await wait(t, 900);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CareNest full feature check', (t) async {
    final results = <String, String>{};
    final store = CareStore.I;

    Future<void> step(String name, Future<void> Function() body) async {
      try {
        if (only.isNotEmpty && !name.contains(only)) return;
        await body();
        results[name] = 'PASS';
      } catch (e, st) {
        final where = st.toString().split('\n').where((l) => l.contains('app_test.dart')).take(2);
        results[name] = 'FAIL: ${e.toString().split('\n').take(3).join(' | ')} @ ${where.join(' <- ')}';
        // recover: close sheets/dialogs/pages back to the home shell
        final nav = t.state<NavigatorState>(find.byType(Navigator).first);
        nav.popUntil((r) => r.isFirst);
        await wait(t, 900);
      }
      // ignore: avoid_print
      print('[STEP] $name -> ${results[name]}');
    }

    app.main();
    await wait(t, 4500); // splash (2.6s) + transition

    await step('Splash -> Home dashboard loads with seeded data', () async {
      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.text("TODAY'S CARE PLAN"), findsOneWidget);
      expect(find.text('Kamala Devi'), findsWidgets);
      expect(store.patients.length, greaterThanOrEqualTo(3));
    });

    await step('Patient carousel swipe changes selected patient', () async {
      final before = store.selectedPatientId;
      await t.drag(find.text('Kamala Devi').first, const Offset(-300, 0));
      await wait(t, 1000);
      expect(store.selectedPatientId, isNot(before));
      await t.drag(find.text('Raghavan Srinivasan').first, const Offset(300, 0));
      await wait(t, 1000);
      expect(store.selected!.name, 'Kamala Devi');
    });

    await step('Home "Give" marks next dose as given (DB)', () async {
      await scrollTo(t, find.text('Give'));
      final takenBefore = store.dosesOn(DateTime.now()).where((d) => d.taken).length;
      await tapIt(t, find.text('Give'));
      expect(find.textContaining('marked as given'), findsOneWidget);
      expect(store.dosesOn(DateTime.now()).where((d) => d.taken).length, takenBefore + 1);
    });

    await step('Record vitals form saves BP and flags High', () async {
      final count = store.vitals.length;
      await scrollTo(t, find.text('Vitals'));
      await tapIt(t, find.text('Vitals'));
      expect(find.text('Record vitals'), findsOneWidget);
      await fill(t, 0, '152');
      await fill(t, 1, '96');
      await tapIt(t, find.text('Save reading'));
      expect(store.vitals.length, count + 1);
      expect(find.textContaining('Blood Pressure saved · High'), findsOneWidget);
      expect(store.latestVital(store.selectedPatientId!, 'bp')!.display, '152/96');
    });

    await step('Vitals form rejects empty reading', () async {
      final count = store.vitals.length;
      await scrollTo(t, find.text('Vitals'));
      await tapIt(t, find.text('Vitals'));
      await tapIt(t, find.text('Save reading'));
      expect(find.text('Please enter a valid reading'), findsOneWidget);
      expect(store.vitals.length, count);
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await wait(t);
    });

    await step('Add medication form saves and appears in Meds tab', () async {
      await scrollTo(t, find.text('Medicine'));
      await tapIt(t, find.text('Medicine'));
      await fill(t, 0, '$tag Med');
      await fill(t, 1, '10 mg');
      await fill(t, 2, 'After food');
      await tapIt(t, find.text('Save medication'));
      expect(store.meds.any((m) => m.name == '$tag Med'), isTrue);
      await tab(t, 2);
      await scrollTo(t, find.text('$tag Med'));
      expect(find.text('$tag Med'), findsWidgets);
    });

    await step('Meds tab: toggle a dose taken then untaken', () async {
      await tab(t, 2);
      final before = store.dosesOn(DateTime.now()).where((d) => d.taken).length;
      final unchecked = find.byIcon(Icons.radio_button_unchecked_rounded);
      await scrollTo(t, unchecked);
      await tapIt(t, unchecked);
      expect(store.dosesOn(DateTime.now()).where((d) => d.taken).length, before + 1);
      final checked = find.byIcon(Icons.check_rounded);
      await scrollTo(t, checked);
      await tapIt(t, checked.last);
      expect(store.dosesOn(DateTime.now()).where((d) => d.taken).length, before);
    });

    await step('Meds tab: patient filter + future day is locked', () async {
      await tab(t, 2);
      await t.scrollUntilVisible(find.text('Raghavan'), -200, scrollable: vertical.first);
      await tapIt(t, find.text('Raghavan'));
      expect(find.text('Metformin'), findsNothing); // Kamala's medicine hidden
      await tapIt(t, find.text('All'));
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      await tapIt(t, find.text('${tomorrow.day}'));
      expect(find.byIcon(Icons.lock_clock_rounded), findsWidgets);
      await tapIt(t, find.text('${DateTime.now().day}'));
    });

    await step('Add task form + validation', () async {
      await tab(t, 3);
      await tapIt(t, find.text('Task'));
      await tapIt(t, find.text('Add task'));
      expect(find.text('Please describe the task'), findsOneWidget);
      await fill(t, 0, '$tag task');
      await tapIt(t, find.text('Add task'));
      expect(store.tasks.any((x) => x.title == '$tag task'), isTrue);
      await scrollTo(t, find.text('$tag task'));
      expect(find.text('$tag task'), findsOneWidget);
    });

    await step('Toggle task done (DB)', () async {
      await tab(t, 3);
      await scrollTo(t, find.text('$tag task'));
      await tapIt(t, find.text('$tag task'));
      expect(store.tasks.firstWhere((x) => x.title == '$tag task').done, isTrue);
    });

    await step('Book appointment + mark completed', () async {
      await tab(t, 3);
      await t.scrollUntilVisible(find.text('Appointments'), -200, scrollable: vertical.first);
      await tapIt(t, find.text('Appointments'));
      await tapIt(t, find.text('Visit'));
      await fill(t, 0, 'Dr. $tag');
      await fill(t, 1, 'Neurologist');
      await fill(t, 2, 'Test Clinic');
      await tapIt(t, find.widgetWithText(GradientButton, 'Book appointment'));
      final a = store.appointments.where((x) => x.doctor == 'Dr. $tag');
      expect(a.length, 1);
      await scrollTo(t, find.text('Dr. $tag'));
      final card = find.ancestor(of: find.text('Dr. $tag'), matching: find.byType(Container)).first;
      await tapIt(t, find.descendant(of: card, matching: find.byIcon(Icons.more_vert_rounded)));
      await tapIt(t, find.text('Mark completed'));
      expect(store.appointments.firstWhere((x) => x.doctor == 'Dr. $tag').status, 'done');
    });

    await step('Add patient + search filter', () async {
      await tab(t, 1);
      await tapIt(t, find.text('Add'));
      await fill(t, 0, '$tag Patient');
      await fill(t, 1, '70');
      await fill(t, 2, 'Asthma');
      await tapIt(t, find.text('Save patient'));
      expect(store.patients.any((p) => p.name == '$tag Patient'), isTrue);
      await t.enterText(find.byType(TextField).first, tag);
      await wait(t);
      expect(find.text('Kamala Devi'), findsNothing);
      expect(find.text('$tag Patient'), findsOneWidget);
    });

    await step('Patient detail: record vital, switch trend, delete patient', () async {
      await tapIt(t, find.text('$tag Patient'), ms: 1200);
      expect(find.text('Health trends'), findsOneWidget);
      await tapIt(t, find.text('Record'));
      await fill(t, 0, '118');
      await fill(t, 1, '76');
      await tapIt(t, find.text('Save reading'));
      final pid = store.patients.firstWhere((p) => p.name == '$tag Patient').id!;
      expect(store.vitalsFor(pid, 'bp').length, 1);
      await scrollTo(t, find.text('118/76 mmHg'));
      expect(find.text('118/76 mmHg'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Glucose'), -250, scrollable: vertical.first);
      await tapIt(t, find.text('Glucose'));
      expect(find.text('LATEST GLUCOSE'), findsOneWidget);
      await t.scrollUntilVisible(find.byIcon(Icons.delete_outline_rounded), -300,
          scrollable: vertical.first);
      await tapIt(t, find.byIcon(Icons.delete_outline_rounded));
      await tapIt(t, find.widgetWithText(FilledButton, 'Delete'), ms: 1200);
      expect(store.patients.any((p) => p.name == '$tag Patient'), isFalse);
      expect(store.vitals.any((v) => v.patientId == pid), isFalse); // cascade delete
      await t.enterText(find.byType(TextField).first, '');
      await wait(t);
    });

    await step('Edit patient saves changes', () async {
      await tab(t, 1);
      await tapIt(t, find.text('Meenakshi Rao'), ms: 1200);
      await tapIt(t, find.byIcon(Icons.edit_rounded));
      await fill(t, 4, 'Morning walk 15 min with support. $tag');
      await tapIt(t, find.text('Save patient'));
      expect(store.patients.firstWhere((p) => p.name == 'Meenakshi Rao').notes, contains(tag));
      t.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
      await wait(t);
    });

    await step('Chat: send message + quick "Share vitals"', () async {
      await tab(t, 4);
      final contact = store.contacts.firstWhere((c) => c.name == 'Priya Raman');
      final before = store.thread(contact.id!).length;
      await scrollTo(t, find.text('Priya Raman'));
      await tapIt(t, find.text('Priya Raman').last, ms: 1200);
      await t.enterText(find.byType(TextField), '$tag hello');
      await tapIt(t, find.byIcon(Icons.send_rounded));
      expect(find.text('$tag hello'), findsOneWidget);
      await tapIt(t, find.text('📊 Share vitals'));
      expect(store.thread(contact.id!).length, before + 2);
      expect(store.thread(contact.id!).last.text, contains('Update for'));
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await wait(t);
    });

    await step('Add emergency contact', () async {
      await tab(t, 4);
      await tapIt(t, find.byIcon(Icons.person_add_alt_rounded));
      await fill(t, 0, '$tag Contact');
      await fill(t, 1, '+91 99999 00000');
      await tapIt(t, find.text('Save contact'));
      expect(store.contacts.any((c) => c.name == '$tag Contact' && c.isEmergency), isTrue);
    });

    await step('SOS: hold 2s raises alert (DB) and reset', () async {
      await tab(t, 0);
      await t.scrollUntilVisible(find.text('SOS'), -300, scrollable: vertical.first);
      final count = store.alerts.length;
      await tapIt(t, find.text('SOS'), ms: 1200);
      expect(find.text('Emergency'), findsOneWidget);
      final g = await t.startGesture(t.getCenter(find.text('HOLD 2 SEC')));
      await wait(t, 2800);
      await g.up();
      await wait(t, 1000);
      expect(find.text('SOS alert raised'), findsOneWidget);
      expect(store.alerts.length, count + 1);
      await tapIt(t, find.textContaining("I'm safe now"));
      await toTop(t);
      expect(find.text('HOLD 2 SEC'), findsOneWidget);
    });

    await step('SOS: short tap does NOT raise alert', () async {
      final count = store.alerts.length;
      final g = await t.startGesture(t.getCenter(find.text('HOLD 2 SEC')));
      await wait(t, 700);
      await g.up();
      await wait(t, 1500);
      expect(store.alerts.length, count);
      expect(find.text('HOLD 2 SEC'), findsOneWidget);
    });

    await step('Emergency type buttons + Medical ID flip', () async {
      await toTop(t);
      await tapIt(t, find.text('Fall'));
      expect(find.text('Fall alert raised'), findsOneWidget);
      await tapIt(t, find.textContaining("I'm safe now"));
      await toTop(t);
      await scrollTo(t, find.text('MEDICAL ID'));
      await tapIt(t, find.text('MEDICAL ID'), ms: 1200);
      expect(find.text('CONDITIONS & MEDICINES'), findsOneWidget);
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await wait(t);
    });

    await step('Health tips: filter + flip card', () async {
      await tab(t, 0);
      await t.scrollUntilVisible(find.byIcon(Icons.lightbulb_rounded), -300,
          scrollable: vertical.first);
      await tapIt(t, find.byIcon(Icons.lightbulb_rounded), ms: 1200);
      expect(find.text('Health tips'), findsOneWidget);
      await tapIt(t, find.text('Heart'));
      expect(find.text('Watch for swelling'), findsOneWidget);
      expect(find.text('Prevent falls at home'), findsNothing);
      await tapIt(t, find.text('Watch for swelling'), ms: 1200);
      expect(find.textContaining('weigh every morning'), findsOneWidget);
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await wait(t);
    });

    await step('Data really persisted in SQLite (fresh reload)', () async {
      await store.load(); // re-read every table from disk
      expect(store.meds.any((m) => m.name == '$tag Med'), isTrue);
      expect(store.tasks.any((x) => x.title == '$tag task' && x.done), isTrue);
      expect(store.appointments.any((a) => a.doctor == 'Dr. $tag'), isTrue);
      expect(store.contacts.any((c) => c.name == '$tag Contact'), isTrue);
      expect(store.messages.any((m) => m.text == '$tag hello'), isTrue);
      final rows = await (await AppDatabase.instance.db).rawQuery('SELECT COUNT(*) c FROM alerts');
      expect(rows.first['c'] as int, greaterThanOrEqualTo(2));
    });

    await step('Delete actions remove test data', () async {
      final db = AppDatabase.instance;
      for (final m in store.meds.where((m) => m.name.startsWith(tag)).toList()) {
        await store.deleteMedication(m.id!);
      }
      for (final x in store.tasks.where((x) => x.title.startsWith(tag)).toList()) {
        await store.deleteTask(x.id!);
      }
      for (final a in store.appointments.where((a) => a.doctor.contains(tag)).toList()) {
        await store.deleteAppointment(a.id!);
      }
      for (final c in store.contacts.where((c) => c.name.startsWith(tag)).toList()) {
        await store.deleteContact(c.id!);
      }
      await db.deleteWhere('messages', 'text LIKE ?', ['$tag%']);
      final p = store.patients.firstWhere((p) => p.name == 'Meenakshi Rao');
      await store.savePatient(Patient(
        id: p.id,
        name: p.name,
        age: p.age,
        gender: p.gender,
        condition: p.condition,
        bloodGroup: p.bloodGroup,
        allergies: p.allergies,
        notes: p.notes.replaceAll(' $tag', ''),
        colorIndex: p.colorIndex,
      ));
      await store.load();
      expect(store.meds.any((m) => m.name.startsWith(tag)), isFalse);
      expect(store.contacts.any((c) => c.name.startsWith(tag)), isFalse);
    });

    // ignore: avoid_print
    print('\n===== RESULTS =====');
    results.forEach((k, v) => print('${v == 'PASS' ? '✅' : '❌'} $k ${v == 'PASS' ? '' : v}'));
    final failed = results.values.where((v) => v != 'PASS').length;
    // ignore: avoid_print
    print('${results.length - failed}/${results.length} passed');
    expect(failed, 0, reason: 'Some feature checks failed (see log above)');
  });
}
