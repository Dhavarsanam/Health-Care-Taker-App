class Patient {
  final int? id;
  final String name;
  final int age;
  final String gender;
  final String condition;
  final String bloodGroup;
  final String allergies;
  final String notes;
  final int colorIndex;

  const Patient({
    this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.condition,
    required this.bloodGroup,
    this.allergies = '',
    this.notes = '',
    this.colorIndex = 0,
  });

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String get firstName => name.trim().split(' ').first;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'age': age,
    'gender': gender,
    'condition': condition,
    'blood_group': bloodGroup,
    'allergies': allergies,
    'notes': notes,
    'color_index': colorIndex,
  };

  factory Patient.fromMap(Map<String, Object?> m) => Patient(
    id: m['id'] as int?,
    name: m['name'] as String,
    age: m['age'] as int,
    gender: m['gender'] as String,
    condition: m['condition'] as String,
    bloodGroup: m['blood_group'] as String,
    allergies: (m['allergies'] as String?) ?? '',
    notes: (m['notes'] as String?) ?? '',
    colorIndex: (m['color_index'] as int?) ?? 0,
  );
}

class Vital {
  final int? id;
  final int patientId;
  final String type;
  final double value;
  final double? value2;
  final DateTime recordedAt;
  final String note;

  const Vital({
    this.id,
    required this.patientId,
    required this.type,
    required this.value,
    this.value2,
    required this.recordedAt,
    this.note = '',
  });

  String get display {
    String f(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    return value2 != null ? '${f(value)}/${f(value2!)}' : f(value);
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'patient_id': patientId,
    'type': type,
    'value': value,
    'value2': value2,
    'recorded_at': recordedAt.millisecondsSinceEpoch,
    'note': note,
  };

  factory Vital.fromMap(Map<String, Object?> m) => Vital(
    id: m['id'] as int?,
    patientId: m['patient_id'] as int,
    type: m['type'] as String,
    value: (m['value'] as num).toDouble(),
    value2: (m['value2'] as num?)?.toDouble(),
    recordedAt: DateTime.fromMillisecondsSinceEpoch(m['recorded_at'] as int),
    note: (m['note'] as String?) ?? '',
  );
}

class Medication {
  final int? id;
  final int patientId;
  final String name;
  final String dosage;
  final String instructions;
  final List<String> times; // "HH:mm"
  final int colorIndex;
  final bool active;

  const Medication({
    this.id,
    required this.patientId,
    required this.name,
    required this.dosage,
    this.instructions = '',
    required this.times,
    this.colorIndex = 0,
    this.active = true,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'patient_id': patientId,
    'name': name,
    'dosage': dosage,
    'instructions': instructions,
    'times': times.join(','),
    'color_index': colorIndex,
    'active': active ? 1 : 0,
  };

  factory Medication.fromMap(Map<String, Object?> m) => Medication(
    id: m['id'] as int?,
    patientId: m['patient_id'] as int,
    name: m['name'] as String,
    dosage: m['dosage'] as String,
    instructions: (m['instructions'] as String?) ?? '',
    times: ((m['times'] as String?) ?? '')
        .split(',')
        .where((e) => e.trim().isNotEmpty)
        .toList(),
    colorIndex: (m['color_index'] as int?) ?? 0,
    active: (m['active'] as int? ?? 1) == 1,
  );
}

class DoseLog {
  final int? id;
  final int medicationId;
  final String date; // yyyy-MM-dd
  final String time; // HH:mm
  const DoseLog({
    this.id,
    required this.medicationId,
    required this.date,
    required this.time,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'medication_id': medicationId,
    'date': date,
    'time': time,
  };

  factory DoseLog.fromMap(Map<String, Object?> m) => DoseLog(
    id: m['id'] as int?,
    medicationId: m['medication_id'] as int,
    date: m['date'] as String,
    time: m['time'] as String,
  );
}

class Appointment {
  final int? id;
  final int patientId;
  final String doctor;
  final String specialty;
  final String location;
  final DateTime dateTime;
  final String notes;
  final String status; // upcoming | done | cancelled

  const Appointment({
    this.id,
    required this.patientId,
    required this.doctor,
    required this.specialty,
    required this.location,
    required this.dateTime,
    this.notes = '',
    this.status = 'upcoming',
  });

  Appointment copyWith({String? status}) => Appointment(
    id: id,
    patientId: patientId,
    doctor: doctor,
    specialty: specialty,
    location: location,
    dateTime: dateTime,
    notes: notes,
    status: status ?? this.status,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'patient_id': patientId,
    'doctor': doctor,
    'specialty': specialty,
    'location': location,
    'date_time': dateTime.millisecondsSinceEpoch,
    'notes': notes,
    'status': status,
  };

  factory Appointment.fromMap(Map<String, Object?> m) => Appointment(
    id: m['id'] as int?,
    patientId: m['patient_id'] as int,
    doctor: m['doctor'] as String,
    specialty: m['specialty'] as String,
    location: m['location'] as String,
    dateTime: DateTime.fromMillisecondsSinceEpoch(m['date_time'] as int),
    notes: (m['notes'] as String?) ?? '',
    status: (m['status'] as String?) ?? 'upcoming',
  );
}

class CareTask {
  final int? id;
  final int? patientId;
  final String title;
  final String category; // Hygiene, Meal, Exercise, Therapy, Other
  final String date; // yyyy-MM-dd
  final String time;
  final bool done;
  final int priority; // 0 low, 1 normal, 2 high

  const CareTask({
    this.id,
    this.patientId,
    required this.title,
    required this.category,
    required this.date,
    required this.time,
    this.done = false,
    this.priority = 1,
  });

  CareTask copyWith({bool? done}) => CareTask(
    id: id,
    patientId: patientId,
    title: title,
    category: category,
    date: date,
    time: time,
    done: done ?? this.done,
    priority: priority,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'patient_id': patientId,
    'title': title,
    'category': category,
    'date': date,
    'time': time,
    'done': done ? 1 : 0,
    'priority': priority,
  };

  factory CareTask.fromMap(Map<String, Object?> m) => CareTask(
    id: m['id'] as int?,
    patientId: m['patient_id'] as int?,
    title: m['title'] as String,
    category: m['category'] as String,
    date: m['date'] as String,
    time: m['time'] as String,
    done: (m['done'] as int? ?? 0) == 1,
    priority: (m['priority'] as int?) ?? 1,
  );
}

class Contact {
  final int? id;
  final String name;
  final String role; // Family | Doctor | Nurse | Service
  final String phone;
  final bool isEmergency;
  final int colorIndex;

  const Contact({
    this.id,
    required this.name,
    required this.role,
    required this.phone,
    this.isEmergency = false,
    this.colorIndex = 0,
  });

  String get initials {
    final parts = name.replaceAll('Dr.', '').trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'role': role,
    'phone': phone,
    'is_emergency': isEmergency ? 1 : 0,
    'color_index': colorIndex,
  };

  factory Contact.fromMap(Map<String, Object?> m) => Contact(
    id: m['id'] as int?,
    name: m['name'] as String,
    role: m['role'] as String,
    phone: m['phone'] as String,
    isEmergency: (m['is_emergency'] as int? ?? 0) == 1,
    colorIndex: (m['color_index'] as int?) ?? 0,
  );
}

class Message {
  final int? id;
  final int contactId;
  final String text;
  final bool fromMe;
  final DateTime sentAt;

  const Message({
    this.id,
    required this.contactId,
    required this.text,
    required this.fromMe,
    required this.sentAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'contact_id': contactId,
    'text': text,
    'from_me': fromMe ? 1 : 0,
    'sent_at': sentAt.millisecondsSinceEpoch,
  };

  factory Message.fromMap(Map<String, Object?> m) => Message(
    id: m['id'] as int?,
    contactId: m['contact_id'] as int,
    text: m['text'] as String,
    fromMe: (m['from_me'] as int) == 1,
    sentAt: DateTime.fromMillisecondsSinceEpoch(m['sent_at'] as int),
  );
}

class AlertLog {
  final int? id;
  final int? patientId;
  final String type;
  final DateTime createdAt;
  final String note;

  const AlertLog({
    this.id,
    this.patientId,
    required this.type,
    required this.createdAt,
    this.note = '',
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'patient_id': patientId,
    'type': type,
    'created_at': createdAt.millisecondsSinceEpoch,
    'note': note,
  };

  factory AlertLog.fromMap(Map<String, Object?> m) => AlertLog(
    id: m['id'] as int?,
    patientId: m['patient_id'] as int?,
    type: m['type'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    note: (m['note'] as String?) ?? '',
  );
}
