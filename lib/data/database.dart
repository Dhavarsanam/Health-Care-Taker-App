import 'dart:math';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Offline SQLite storage for every piece of app data.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'carenest.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createTables(db);
        await _seed(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE patients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        age INTEGER NOT NULL,
        gender TEXT NOT NULL,
        condition TEXT NOT NULL,
        blood_group TEXT NOT NULL,
        allergies TEXT,
        notes TEXT,
        color_index INTEGER DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE vitals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
        type TEXT NOT NULL,
        value REAL NOT NULL,
        value2 REAL,
        recorded_at INTEGER NOT NULL,
        note TEXT
      )''');
    await db.execute('''
      CREATE TABLE medications(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        instructions TEXT,
        times TEXT NOT NULL,
        color_index INTEGER DEFAULT 0,
        active INTEGER DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE dose_logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medication_id INTEGER NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        time TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE appointments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
        doctor TEXT NOT NULL,
        specialty TEXT NOT NULL,
        location TEXT NOT NULL,
        date_time INTEGER NOT NULL,
        notes TEXT,
        status TEXT DEFAULT 'upcoming'
      )''');
    await db.execute('''
      CREATE TABLE tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER REFERENCES patients(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        done INTEGER DEFAULT 0,
        priority INTEGER DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE contacts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        phone TEXT NOT NULL,
        is_emergency INTEGER DEFAULT 0,
        color_index INTEGER DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE messages(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        contact_id INTEGER NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
        text TEXT NOT NULL,
        from_me INTEGER NOT NULL,
        sent_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE alerts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL,
        type TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        note TEXT
      )''');
  }

  /// Demo data so the app feels alive on first launch.
  Future<void> _seed(Database db) async {
    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    final rnd = Random(42);
    final batch = db.batch();

    final patients = [
      [
        'Kamala Devi',
        78,
        'Female',
        'Type 2 Diabetes · Hypertension',
        'B+',
        'Penicillin',
        'Prefers soft diet. Hearing aid on the left ear.',
        0,
      ],
      [
        'Raghavan Srinivasan',
        82,
        'Male',
        'Heart Failure · Arthritis',
        'O+',
        'None',
        'Uses a walker. Monitor ankle swelling daily.',
        4,
      ],
      [
        'Meenakshi Rao',
        69,
        'Female',
        'Hypothyroidism · Osteoporosis',
        'A-',
        'Sulfa drugs',
        'Morning walk 15 min with support.',
        5,
      ],
    ];
    for (var i = 0; i < patients.length; i++) {
      final pt = patients[i];
      batch.insert('patients', {
        'id': i + 1,
        'name': pt[0],
        'age': pt[1],
        'gender': pt[2],
        'condition': pt[3],
        'blood_group': pt[4],
        'allergies': pt[5],
        'notes': pt[6],
        'color_index': pt[7],
      });
    }

    // 10 days of vitals for each patient
    for (var pid = 1; pid <= 3; pid++) {
      for (var d = 9; d >= 0; d--) {
        final t = DateTime(
          now.year,
          now.month,
          now.day - d,
          8 + rnd.nextInt(3),
          rnd.nextInt(60),
        );
        double j(double base, double spread) =>
            base + (rnd.nextDouble() * 2 - 1) * spread;
        final sys = j(pid == 1 ? 134 : 124, 10).roundToDouble();
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'bp',
          'value': sys,
          'value2': (sys - 45 + rnd.nextInt(8)).toDouble(),
          'recorded_at': t.millisecondsSinceEpoch,
        });
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'glucose',
          'value': j(pid == 1 ? 138 : 104, 18).roundToDouble(),
          'recorded_at': t.millisecondsSinceEpoch,
        });
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'heart',
          'value': j(pid == 2 ? 86 : 74, 8).roundToDouble(),
          'recorded_at': t.millisecondsSinceEpoch,
        });
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'spo2',
          'value': j(pid == 2 ? 95 : 97.5, 1.5).clamp(90, 100).roundToDouble(),
          'recorded_at': t.millisecondsSinceEpoch,
        });
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'temp',
          'value': double.parse(j(98.2, 0.6).toStringAsFixed(1)),
          'recorded_at': t.millisecondsSinceEpoch,
        });
        batch.insert('vitals', {
          'patient_id': pid,
          'type': 'weight',
          'value': double.parse(
            j(<double>[0, 61, 72, 56][pid], 0.6).toStringAsFixed(1),
          ),
          'recorded_at': t.millisecondsSinceEpoch,
        });
      }
    }

    final meds = [
      [
        1,
        'Metformin',
        '500 mg · 1 tablet',
        'After breakfast & dinner',
        '08:30,20:30',
        3,
      ],
      [1, 'Amlodipine', '5 mg · 1 tablet', 'Morning, with water', '08:00', 2],
      [1, 'Vitamin D3', '1000 IU · 1 capsule', 'After lunch', '13:30', 1],
      [
        2,
        'Furosemide',
        '40 mg · 1 tablet',
        'Morning, empty stomach',
        '07:00',
        4,
      ],
      [
        2,
        'Carvedilol',
        '6.25 mg · 1 tablet',
        'With food, twice daily',
        '09:00,21:00',
        5,
      ],
      [2, 'Aspirin', '75 mg · 1 tablet', 'After lunch', '14:00', 0],
      [
        3,
        'Levothyroxine',
        '50 mcg · 1 tablet',
        '30 min before breakfast',
        '06:30',
        1,
      ],
      [3, 'Calcium + D3', '500 mg · 1 tablet', 'After dinner', '20:00', 6],
    ];
    for (var i = 0; i < meds.length; i++) {
      final m = meds[i];
      batch.insert('medications', {
        'id': i + 1,
        'patient_id': m[0],
        'name': m[1],
        'dosage': m[2],
        'instructions': m[3],
        'times': m[4],
        'color_index': m[5],
        'active': 1,
      });
    }
    batch.insert('dose_logs', {
      'medication_id': 2,
      'date': today,
      'time': '08:00',
    });
    batch.insert('dose_logs', {
      'medication_id': 4,
      'date': today,
      'time': '07:00',
    });
    batch.insert('dose_logs', {
      'medication_id': 7,
      'date': today,
      'time': '06:30',
    });

    final appts = [
      [
        1,
        'Dr. Arun Kumar',
        'Endocrinologist',
        'Apollo Clinic, Adyar',
        1,
        10,
        30,
        'Bring last 2 weeks glucose log',
      ],
      [
        2,
        'Dr. Sneha Iyer',
        'Cardiologist',
        'Fortis Heart Centre',
        2,
        16,
        0,
        'ECG + echo follow-up',
      ],
      [
        3,
        'Dr. Vikram Shah',
        'Orthopedic',
        'City Care Hospital',
        4,
        11,
        15,
        'Bone density review',
      ],
      [
        1,
        'Dr. Meera Nair',
        'Ophthalmologist',
        'Sankara Eye Care',
        7,
        9,
        0,
        'Diabetic retina check',
      ],
      [
        2,
        'Dr. Sneha Iyer',
        'Cardiologist',
        'Fortis Heart Centre',
        -6,
        15,
        0,
        'Routine review',
      ],
    ];
    for (final a in appts) {
      final dt = DateTime(
        now.year,
        now.month,
        now.day + (a[4] as int),
        a[5] as int,
        a[6] as int,
      );
      batch.insert('appointments', {
        'patient_id': a[0],
        'doctor': a[1],
        'specialty': a[2],
        'location': a[3],
        'date_time': dt.millisecondsSinceEpoch,
        'notes': a[7],
        'status': (a[4] as int) < 0 ? 'done' : 'upcoming',
      });
    }

    final tasks = [
      [1, 'Morning sponge bath', 'Hygiene', '07:30', 1, 1],
      [1, 'Check blood sugar before lunch', 'Monitoring', '12:30', 0, 2],
      [2, 'Assisted walk – 10 minutes', 'Exercise', '10:00', 0, 1],
      [2, 'Low-salt lunch', 'Meal', '13:00', 0, 2],
      [3, 'Physiotherapy stretches', 'Therapy', '17:00', 0, 1],
      [null, 'Refill pill organiser', 'Other', '19:00', 0, 0],
    ];
    for (final t in tasks) {
      batch.insert('tasks', {
        'patient_id': t[0],
        'title': t[1],
        'category': t[2],
        'date': today,
        'time': t[3],
        'done': t[4],
        'priority': t[5],
      });
    }

    final contacts = [
      ['Priya Raman', 'Family', '+91 90000 11111', 1, 2],
      ['Dr. Arun Kumar', 'Doctor', '+91 90000 22222', 1, 0],
      ['Nurse Lakshmi', 'Nurse', '+91 90000 33333', 0, 1],
      ['Karthik Raman', 'Family', '+91 90000 44444', 1, 4],
      ['Ambulance', 'Service', '108', 1, 3],
    ];
    for (var i = 0; i < contacts.length; i++) {
      final c = contacts[i];
      batch.insert('contacts', {
        'id': i + 1,
        'name': c[0],
        'role': c[1],
        'phone': c[2],
        'is_emergency': c[3],
        'color_index': c[4],
      });
    }

    final msgs = [
      [1, 'Hi! How was Amma\'s sugar level this morning?', 0, 95],
      [
        1,
        'It was 132 before breakfast. She had her Metformin on time 👍',
        1,
        90,
      ],
      [
        1,
        'Great, thank you so much. Please remind her about the eye check-up next week.',
        0,
        85,
      ],
      [
        2,
        'Please continue Amlodipine 5mg and share the BP log before the next visit.',
        0,
        300,
      ],
      [2, 'Sure doctor, I\'ll send the weekly summary on Friday.', 1, 280],
      [3, 'I\'ll come at 5 pm for the physiotherapy session today.', 0, 40],
      [4, 'Can you send me Appa\'s latest ECG report?', 0, 600],
    ];
    for (final m in msgs) {
      batch.insert('messages', {
        'contact_id': m[0],
        'text': m[1],
        'from_me': m[2],
        'sent_at': now
            .subtract(Duration(minutes: m[3] as int))
            .millisecondsSinceEpoch,
      });
    }

    await batch.commit(noResult: true);
  }

  // ---------- generic helpers ----------
  Future<List<Map<String, Object?>>> all(
    String table, {
    String? orderBy,
  }) async => (await db).query(table, orderBy: orderBy);

  Future<int> insert(String table, Map<String, Object?> values) async {
    final v = Map<String, Object?>.from(values)..remove('id');
    return (await db).insert(table, v);
  }

  Future<void> update(String table, int id, Map<String, Object?> values) async {
    final v = Map<String, Object?>.from(values)..remove('id');
    await (await db).update(table, v, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String table, int id) async {
    await (await db).delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteWhere(
    String table,
    String where,
    List<Object?> args,
  ) async {
    await (await db).delete(table, where: where, whereArgs: args);
  }
}
