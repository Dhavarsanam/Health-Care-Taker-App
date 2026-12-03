import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'database.dart';
import 'models.dart';

String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

class DoseItem {
  final Medication med;
  final String time;
  final bool taken;
  const DoseItem(this.med, this.time, this.taken);

  int get minutes {
    final p = time.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }
}

/// App-wide state backed by SQLite. Screens listen with ListenableBuilder.
class CareStore extends ChangeNotifier {
  CareStore._();
  static final CareStore I = CareStore._();

  final _db = AppDatabase.instance;

  bool loaded = false;
  List<Patient> patients = [];
  List<Vital> vitals = [];
  List<Medication> meds = [];
  List<DoseLog> doseLogs = [];
  List<Appointment> appointments = [];
  List<CareTask> tasks = [];
  List<Contact> contacts = [];
  List<Message> messages = [];
  List<AlertLog> alerts = [];
  int? selectedPatientId;

  Future<void> load() async {
    patients = (await _db.all(
      'patients',
      orderBy: 'id',
    )).map(Patient.fromMap).toList();
    vitals = (await _db.all(
      'vitals',
      orderBy: 'recorded_at',
    )).map(Vital.fromMap).toList();
    meds = (await _db.all(
      'medications',
      orderBy: 'id',
    )).map(Medication.fromMap).toList();
    doseLogs = (await _db.all('dose_logs')).map(DoseLog.fromMap).toList();
    appointments = (await _db.all(
      'appointments',
      orderBy: 'date_time',
    )).map(Appointment.fromMap).toList();
    tasks = (await _db.all(
      'tasks',
      orderBy: 'time',
    )).map(CareTask.fromMap).toList();
    contacts = (await _db.all(
      'contacts',
      orderBy: 'id',
    )).map(Contact.fromMap).toList();
    messages = (await _db.all(
      'messages',
      orderBy: 'sent_at',
    )).map(Message.fromMap).toList();
    alerts = (await _db.all(
      'alerts',
      orderBy: 'created_at DESC',
    )).map(AlertLog.fromMap).toList();
    if (selectedPatientId == null || patient(selectedPatientId) == null) {
      selectedPatientId = patients.isEmpty ? null : patients.first.id;
    }
    loaded = true;
    notifyListeners();
  }

  // ---------- lookups ----------
  Patient? patient(int? id) {
    for (final p in patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  Patient? get selected => patient(selectedPatientId);

  void select(int? id) {
    selectedPatientId = id;
    notifyListeners();
  }

  Contact? contact(int id) {
    for (final c in contacts) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Vital> vitalsFor(int patientId, String type) =>
      vitals.where((v) => v.patientId == patientId && v.type == type).toList();

  Vital? latestVital(int patientId, String type) {
    final l = vitalsFor(patientId, type);
    return l.isEmpty ? null : l.last;
  }

  List<Medication> medsFor(int? patientId) => meds
      .where((m) => m.active && (patientId == null || m.patientId == patientId))
      .toList();

  List<DoseItem> dosesOn(DateTime day, {int? patientId}) {
    final key = dayKey(day);
    final out = <DoseItem>[];
    for (final m in medsFor(patientId)) {
      for (final t in m.times) {
        final taken = doseLogs.any(
          (l) => l.medicationId == m.id && l.date == key && l.time == t,
        );
        out.add(DoseItem(m, t, taken));
      }
    }
    out.sort((a, b) => a.minutes.compareTo(b.minutes));
    return out;
  }

  List<CareTask> tasksOn(DateTime day, {int? patientId}) {
    final key = dayKey(day);
    return tasks
        .where(
          (t) =>
              t.date == key && (patientId == null || t.patientId == patientId),
        )
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  List<Appointment> get upcoming {
    final now = DateTime.now().subtract(const Duration(hours: 2));
    return appointments
        .where((a) => a.status == 'upcoming' && a.dateTime.isAfter(now))
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<Message> thread(int contactId) =>
      messages.where((m) => m.contactId == contactId).toList();

  Message? lastMessage(int contactId) {
    final t = thread(contactId);
    return t.isEmpty ? null : t.last;
  }

  /// Fraction of today's doses + tasks that are complete.
  double todayProgress() {
    final d = dosesOn(DateTime.now());
    final t = tasksOn(DateTime.now());
    final total = d.length + t.length;
    if (total == 0) return 0;
    return (d.where((e) => e.taken).length + t.where((e) => e.done).length) /
        total;
  }

  // ---------- patients ----------
  Future<int> savePatient(Patient p) async {
    int id;
    if (p.id == null) {
      id = await _db.insert('patients', p.toMap());
      selectedPatientId = id;
    } else {
      id = p.id!;
      await _db.update('patients', id, p.toMap());
    }
    await load();
    return id;
  }

  Future<void> deletePatient(int id) async {
    await _db.delete('patients', id);
    if (selectedPatientId == id) selectedPatientId = null;
    await load();
  }

  // ---------- vitals ----------
  Future<void> addVital(Vital v) async {
    await _db.insert('vitals', v.toMap());
    await load();
  }

  Future<void> deleteVital(int id) async {
    await _db.delete('vitals', id);
    await load();
  }

  // ---------- medications ----------
  Future<void> saveMedication(Medication m) async {
    if (m.id == null) {
      await _db.insert('medications', m.toMap());
    } else {
      await _db.update('medications', m.id!, m.toMap());
    }
    await load();
  }

  Future<void> deleteMedication(int id) async {
    await _db.delete('medications', id);
    await load();
  }

  Future<void> toggleDose(DoseItem d, DateTime day) async {
    final key = dayKey(day);
    if (d.taken) {
      await _db.deleteWhere(
        'dose_logs',
        'medication_id = ? AND date = ? AND time = ?',
        [d.med.id, key, d.time],
      );
    } else {
      await _db.insert(
        'dose_logs',
        DoseLog(medicationId: d.med.id!, date: key, time: d.time).toMap(),
      );
    }
    await load();
  }

  // ---------- appointments ----------
  Future<void> addAppointment(Appointment a) async {
    await _db.insert('appointments', a.toMap());
    await load();
  }

  Future<void> setAppointmentStatus(Appointment a, String status) async {
    await _db.update('appointments', a.id!, a.copyWith(status: status).toMap());
    await load();
  }

  Future<void> deleteAppointment(int id) async {
    await _db.delete('appointments', id);
    await load();
  }

  // ---------- tasks ----------
  Future<void> addTask(CareTask t) async {
    await _db.insert('tasks', t.toMap());
    await load();
  }

  Future<void> toggleTask(CareTask t) async {
    await _db.update('tasks', t.id!, t.copyWith(done: !t.done).toMap());
    await load();
  }

  Future<void> deleteTask(int id) async {
    await _db.delete('tasks', id);
    await load();
  }

  // ---------- contacts & messages ----------
  Future<void> addContact(Contact c) async {
    await _db.insert('contacts', c.toMap());
    await load();
  }

  Future<void> deleteContact(int id) async {
    await _db.delete('contacts', id);
    await load();
  }

  Future<void> sendMessage(int contactId, String text) async {
    await _db.insert(
      'messages',
      Message(
        contactId: contactId,
        text: text,
        fromMe: true,
        sentAt: DateTime.now(),
      ).toMap(),
    );
    await load();
  }

  // ---------- alerts ----------
  Future<void> logAlert(String type, {String note = ''}) async {
    await _db.insert(
      'alerts',
      AlertLog(
        patientId: selectedPatientId,
        type: type,
        createdAt: DateTime.now(),
        note: note,
      ).toMap(),
    );
    await load();
  }
}
