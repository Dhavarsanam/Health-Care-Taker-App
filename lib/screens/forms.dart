import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';

// ---------------------------------------------------------------- patient
Future<void> showPatientForm(BuildContext context, {Patient? patient}) =>
    showFormSheet(
      context,
      title: patient == null ? 'New patient' : 'Edit patient',
      icon: Icons.person_add_alt_1_rounded,
      child: _PatientForm(patient: patient),
    );

class _PatientForm extends StatefulWidget {
  final Patient? patient;
  const _PatientForm({this.patient});
  @override
  State<_PatientForm> createState() => _PatientFormState();
}

class _PatientFormState extends State<_PatientForm> {
  late final _name = TextEditingController(text: widget.patient?.name);
  late final _age = TextEditingController(text: widget.patient?.age.toString());
  late final _cond = TextEditingController(text: widget.patient?.condition);
  late final _allergy = TextEditingController(text: widget.patient?.allergies);
  late final _notes = TextEditingController(text: widget.patient?.notes);
  late String _gender = widget.patient?.gender ?? 'Female';
  late String _blood = widget.patient?.bloodGroup ?? 'O+';
  late int _color = widget.patient?.colorIndex ?? CareStore.I.patients.length;

  Future<void> _save() async {
    final age = int.tryParse(_age.text.trim());
    if (_name.text.trim().isEmpty || age == null) {
      toast(
        context,
        'Please enter a name and valid age',
        icon: Icons.error_rounded,
      );
      return;
    }
    await CareStore.I.savePatient(
      Patient(
        id: widget.patient?.id,
        name: _name.text.trim(),
        age: age,
        gender: _gender,
        condition: _cond.text.trim().isEmpty
            ? 'General care'
            : _cond.text.trim(),
        bloodGroup: _blood,
        allergies: _allergy.text.trim(),
        notes: _notes.text.trim(),
        colorIndex: _color,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Avatar(
            initials: _name.text.trim().isEmpty
                ? '+'
                : Patient(
                    name: _name.text,
                    age: 0,
                    gender: '',
                    condition: '',
                    bloodGroup: '',
                  ).initials,
            colorIndex: _color,
            size: 80,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Wrap(
            spacing: 10,
            children: [
              for (var i = 0; i < AppGradients.all.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: AppGradients.all[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _color ? AppColors.ink : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const FieldLabel('Full name'),
        TextField(
          controller: _name,
          onChanged: (_) => setState(() {}),
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Kamala Devi'),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Age'),
                  TextField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '75'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Gender'),
                  ChoiceRow<String>(
                    options: const [
                      ('Female', 'Female'),
                      ('Male', 'Male'),
                      ('Other', 'Other'),
                    ],
                    value: _gender,
                    onChanged: (v) => setState(() => _gender = v),
                  ),
                ],
              ),
            ),
          ],
        ),
        const FieldLabel('Blood group'),
        ChoiceRow<String>(
          options: [
            for (final b in ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'])
              (b, b),
          ],
          value: _blood,
          onChanged: (v) => setState(() => _blood = v),
        ),
        const FieldLabel('Conditions'),
        TextField(
          controller: _cond,
          decoration: const InputDecoration(
            hintText: 'Diabetes · Hypertension',
          ),
        ),
        const FieldLabel('Allergies'),
        TextField(
          controller: _allergy,
          decoration: const InputDecoration(hintText: 'None'),
        ),
        const FieldLabel('Care notes'),
        TextField(
          controller: _notes,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Diet, mobility, preferences…',
          ),
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Save patient',
          icon: Icons.check_rounded,
          onTap: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- vital
Future<void> showVitalForm(
  BuildContext context,
  int patientId, {
  String type = 'bp',
}) => showFormSheet(
  context,
  title: 'Record vitals',
  icon: Icons.monitor_heart_rounded,
  child: _VitalForm(patientId: patientId, type: type),
);

class _VitalForm extends StatefulWidget {
  final int patientId;
  final String type;
  const _VitalForm({required this.patientId, required this.type});
  @override
  State<_VitalForm> createState() => _VitalFormState();
}

class _VitalFormState extends State<_VitalForm> {
  late String _type = widget.type;
  final _v1 = TextEditingController();
  final _v2 = TextEditingController();
  final _note = TextEditingController();

  Future<void> _save() async {
    final meta = VitalMeta.of(_type);
    final a = double.tryParse(_v1.text.trim());
    final b = meta.dual ? double.tryParse(_v2.text.trim()) : null;
    if (a == null || (meta.dual && b == null)) {
      toast(context, 'Please enter a valid reading', icon: Icons.error_rounded);
      return;
    }
    await CareStore.I.addVital(
      Vital(
        patientId: widget.patientId,
        type: _type,
        value: a,
        value2: b,
        recordedAt: DateTime.now(),
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, '${meta.label} saved · ${meta.status(a, b)}');
  }

  @override
  Widget build(BuildContext context) {
    final meta = VitalMeta.of(_type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: [
            for (final m in VitalMeta.all)
              GestureDetector(
                onTap: () => setState(() => _type = m.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    gradient: m.key == _type ? m.gradient : null,
                    color: m.key == _type ? null : const Color(0xFFF5F6FB),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: m.key == _type
                        ? softShadow(m.gradient.colors.last, 0.35)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        m.icon,
                        color: m.key == _type
                            ? Colors.white
                            : m.gradient.colors.last,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: m.key == _type ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        FieldLabel(
          meta.dual
              ? 'Systolic / Diastolic (${meta.unit})'
              : 'Reading (${meta.unit})',
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _v1,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  hintText: meta.dual ? '120' : meta.low.toStringAsFixed(0),
                ),
              ),
            ),
            if (meta.dual) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '/',
                  style: TextStyle(fontSize: 26, color: AppColors.sub),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _v2,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(hintText: '80'),
                ),
              ),
            ],
          ],
        ),
        if (meta.key != 'weight')
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              'Normal range: ${meta.low.toStringAsFixed(0)} – ${meta.high.toStringAsFixed(meta.key == 'temp' ? 1 : 0)} ${meta.unit}',
              style: T.sub,
            ),
          ),
        const FieldLabel('Note (optional)'),
        TextField(
          controller: _note,
          decoration: const InputDecoration(hintText: 'After meal, resting…'),
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Save reading',
          icon: Icons.check_rounded,
          gradient: meta.gradient,
          onTap: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- medication
Future<void> showMedicationForm(BuildContext context, {int? patientId}) =>
    showFormSheet(
      context,
      title: 'Add medication',
      icon: Icons.medication_liquid_rounded,
      child: _MedForm(patientId: patientId),
    );

class _MedForm extends StatefulWidget {
  final int? patientId;
  const _MedForm({this.patientId});
  @override
  State<_MedForm> createState() => _MedFormState();
}

class _MedFormState extends State<_MedForm> {
  late int? _pid = widget.patientId ?? CareStore.I.selectedPatientId;
  final _name = TextEditingController();
  final _dose = TextEditingController();
  final _instr = TextEditingController();
  final List<String> _times = ['08:00'];
  int _color = 0;

  Future<void> _addTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
    );
    if (t != null) {
      setState(
        () => _times
          ..add(toHHmm(t))
          ..sort(),
      );
    }
  }

  Future<void> _save() async {
    if (_pid == null || _name.text.trim().isEmpty || _times.isEmpty) {
      toast(
        context,
        'Choose a patient, name and at least one time',
        icon: Icons.error_rounded,
      );
      return;
    }
    await CareStore.I.saveMedication(
      Medication(
        patientId: _pid!,
        name: _name.text.trim(),
        dosage: _dose.text.trim().isEmpty ? '1 tablet' : _dose.text.trim(),
        instructions: _instr.text.trim(),
        times: _times.toSet().toList()..sort(),
        colorIndex: _color,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Patient'),
        ChoiceRow<int?>(
          options: [for (final p in CareStore.I.patients) (p.id, p.firstName)],
          value: _pid,
          onChanged: (v) => setState(() => _pid = v),
        ),
        const FieldLabel('Medicine name'),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Metformin'),
        ),
        const FieldLabel('Dosage'),
        TextField(
          controller: _dose,
          decoration: const InputDecoration(hintText: '500 mg · 1 tablet'),
        ),
        const FieldLabel('Instructions'),
        TextField(
          controller: _instr,
          decoration: const InputDecoration(hintText: 'After food'),
        ),
        const FieldLabel('Reminder times'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _times)
              Chip(
                label: Text(
                  fmtTime(t),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onDeleted: () => setState(() => _times.remove(t)),
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ActionChip(
              avatar: const Icon(
                Icons.add_alarm_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              label: const Text('Add time'),
              onPressed: _addTime,
              side: BorderSide.none,
              backgroundColor: const Color(0xFFF1F3FA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
        const FieldLabel('Pill colour'),
        Wrap(
          spacing: 10,
          children: [
            for (var i = 0; i < AppGradients.all.length; i++)
              GestureDetector(
                onTap: () => setState(() => _color = i),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: AppGradients.all[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i == _color ? AppColors.ink : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Save medication',
          icon: Icons.check_rounded,
          onTap: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- appointment
Future<void> showAppointmentForm(BuildContext context) => showFormSheet(
  context,
  title: 'Book appointment',
  icon: Icons.event_available_rounded,
  child: const _ApptForm(),
);

class _ApptForm extends StatefulWidget {
  const _ApptForm();
  @override
  State<_ApptForm> createState() => _ApptFormState();
}

class _ApptFormState extends State<_ApptForm> {
  int? _pid = CareStore.I.selectedPatientId;
  final _doctor = TextEditingController();
  final _spec = TextEditingController();
  final _loc = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);

  Future<void> _save() async {
    if (_pid == null || _doctor.text.trim().isEmpty) {
      toast(
        context,
        'Choose a patient and enter the doctor',
        icon: Icons.error_rounded,
      );
      return;
    }
    await CareStore.I.addAppointment(
      Appointment(
        patientId: _pid!,
        doctor: _doctor.text.trim(),
        specialty: _spec.text.trim().isEmpty
            ? 'General Physician'
            : _spec.text.trim(),
        location: _loc.text.trim().isEmpty ? 'Clinic' : _loc.text.trim(),
        dateTime: DateTime(
          _date.year,
          _date.month,
          _date.day,
          _time.hour,
          _time.minute,
        ),
        notes: _notes.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Patient'),
        ChoiceRow<int?>(
          options: [for (final p in CareStore.I.patients) (p.id, p.firstName)],
          value: _pid,
          onChanged: (v) => setState(() => _pid = v),
        ),
        const FieldLabel('Doctor'),
        TextField(
          controller: _doctor,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Dr. Sneha Iyer'),
        ),
        const FieldLabel('Specialty'),
        TextField(
          controller: _spec,
          decoration: const InputDecoration(hintText: 'Cardiologist'),
        ),
        const FieldLabel('Location'),
        TextField(
          controller: _loc,
          decoration: const InputDecoration(hintText: 'Hospital / clinic'),
        ),
        const FieldLabel('Date & time'),
        Row(
          children: [
            Expanded(
              child: PickerField(
                icon: Icons.calendar_month_rounded,
                text: DateFormat('d MMM yyyy').format(_date),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PickerField(
                icon: Icons.schedule_rounded,
                text: _time.format(context),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );
                  if (t != null) setState(() => _time = t);
                },
              ),
            ),
          ],
        ),
        const FieldLabel('Notes'),
        TextField(
          controller: _notes,
          decoration: const InputDecoration(hintText: 'Reports to carry…'),
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Book appointment',
          icon: Icons.check_rounded,
          gradient: AppGradients.ocean,
          onTap: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- task
const taskCategories = [
  ('Hygiene', Icons.shower_rounded),
  ('Meal', Icons.restaurant_rounded),
  ('Exercise', Icons.directions_walk_rounded),
  ('Therapy', Icons.self_improvement_rounded),
  ('Monitoring', Icons.monitor_heart_rounded),
  ('Other', Icons.task_alt_rounded),
];

IconData taskIcon(String c) => taskCategories
    .firstWhere((e) => e.$1 == c, orElse: () => taskCategories.last)
    .$2;

Future<void> showTaskForm(BuildContext context, {DateTime? date}) =>
    showFormSheet(
      context,
      title: 'New care task',
      icon: Icons.add_task_rounded,
      child: _TaskForm(date: date),
    );

class _TaskForm extends StatefulWidget {
  final DateTime? date;
  const _TaskForm({this.date});
  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  int? _pid = CareStore.I.selectedPatientId;
  final _title = TextEditingController();
  String _cat = 'Hygiene';
  int _priority = 1;
  late DateTime _date = widget.date ?? DateTime.now();
  TimeOfDay _time = TimeOfDay.now();

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      toast(context, 'Please describe the task', icon: Icons.error_rounded);
      return;
    }
    await CareStore.I.addTask(
      CareTask(
        patientId: _pid,
        title: _title.text.trim(),
        category: _cat,
        date: dayKey(_date),
        time: toHHmm(_time),
        priority: _priority,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Task'),
        TextField(
          controller: _title,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'e.g. Help with evening walk',
          ),
        ),
        const FieldLabel('For'),
        ChoiceRow<int?>(
          options: [
            (null, 'Everyone'),
            for (final p in CareStore.I.patients) (p.id, p.firstName),
          ],
          value: _pid,
          onChanged: (v) => setState(() => _pid = v),
        ),
        const FieldLabel('Category'),
        ChoiceRow<String>(
          options: [for (final c in taskCategories) (c.$1, c.$1)],
          value: _cat,
          onChanged: (v) => setState(() => _cat = v),
        ),
        const FieldLabel('Priority'),
        ChoiceRow<int>(
          options: const [(0, 'Low'), (1, 'Normal'), (2, 'High')],
          value: _priority,
          onChanged: (v) => setState(() => _priority = v),
        ),
        const FieldLabel('When'),
        Row(
          children: [
            Expanded(
              child: PickerField(
                icon: Icons.calendar_month_rounded,
                text: DateFormat('d MMM').format(_date),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 30),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PickerField(
                icon: Icons.schedule_rounded,
                text: _time.format(context),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );
                  if (t != null) setState(() => _time = t);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Add task',
          icon: Icons.check_rounded,
          gradient: AppGradients.teal,
          onTap: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- contact
Future<void> showContactForm(BuildContext context) => showFormSheet(
  context,
  title: 'Add contact',
  icon: Icons.person_add_rounded,
  child: const _ContactForm(),
);

class _ContactForm extends StatefulWidget {
  const _ContactForm();
  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _role = 'Family';
  bool _emergency = true;

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      toast(context, 'Name and phone are required', icon: Icons.error_rounded);
      return;
    }
    await CareStore.I.addContact(
      Contact(
        name: _name.text.trim(),
        role: _role,
        phone: _phone.text.trim(),
        isEmergency: _emergency,
        colorIndex: CareStore.I.contacts.length,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Name'),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Full name'),
        ),
        const FieldLabel('Phone'),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: '+91 …'),
        ),
        const FieldLabel('Role'),
        ChoiceRow<String>(
          options: const [
            ('Family', 'Family'),
            ('Doctor', 'Doctor'),
            ('Nurse', 'Nurse'),
            ('Service', 'Service'),
          ],
          value: _role,
          onChanged: (v) => setState(() => _role = v),
        ),
        const SizedBox(height: 10),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _emergency,
          onChanged: (v) => setState(() => _emergency = v),
          title: const Text('Emergency contact', style: T.h3),
          subtitle: const Text('Notified when SOS is triggered', style: T.sub),
        ),
        const SizedBox(height: 16),
        GradientButton(
          label: 'Save contact',
          icon: Icons.check_rounded,
          onTap: _save,
        ),
      ],
    );
  }
}
