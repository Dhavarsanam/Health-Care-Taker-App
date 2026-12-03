import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/painters.dart';
import 'emergency_screen.dart';
import 'forms.dart';
import 'home_shell.dart';
import 'patient_detail_screen.dart';
import 'tips_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = store.selected;
        final top = MediaQuery.of(context).padding.top;
        return ListView(
          padding: EdgeInsets.fromLTRB(0, top + 12, 0, 130),
          children: [
            // ---------- header
            FadeSlideIn(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat(
                              'EEEE, d MMMM',
                            ).format(DateTime.now()).toUpperCase(),
                            style: T.tiny,
                          ),
                          const SizedBox(height: 4),
                          Text('${_greeting()} 👋', style: T.h1),
                        ],
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.lightbulb_rounded,
                      color: AppColors.amber,
                      onTap: () => Navigator.push(
                        context,
                        DepthRoute(const TipsScreen()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const _SosMini(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // ---------- progress hero
            FadeSlideIn(
              delay: 80,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ProgressHero(store: store),
              ),
            ),
            const SizedBox(height: 26),
            // ---------- 3D carousel
            FadeSlideIn(
              delay: 160,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SectionHeader(
                  'Your patients',
                  action: 'See all',
                  onAction: () => HomeShell.of(context)?.go(1),
                ),
              ),
            ),
            FadeSlideIn(delay: 200, child: _PatientCarousel(store: store)),
            if (p != null) ...[
              const SizedBox(height: 18),
              FadeSlideIn(
                delay: 260,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SectionHeader(
                    '${p.firstName}\'s vitals',
                    action: '+ Record',
                    onAction: () => showVitalForm(context, p.id!),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _VitalsGrid(patient: p, store: store),
              ),
            ],
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: 420,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SectionHeader('Quick actions'),
              ),
            ),
            FadeSlideIn(
              delay: 460,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _QuickActions(patient: p),
              ),
            ),
            const SizedBox(height: 22),
            FadeSlideIn(
              delay: 520,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _NextUp(store: store),
              ),
            ),
            const SizedBox(height: 22),
            FadeSlideIn(
              delay: 580,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SectionHeader(
                  'Tip of the day',
                  action: 'More tips',
                  onAction: () =>
                      Navigator.push(context, DepthRoute(const TipsScreen())),
                ),
              ),
            ),
            FadeSlideIn(
              delay: 620,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TipFlipCard(
                  tip: healthTips[DateTime.now().day % healthTips.length],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SosMini extends StatelessWidget {
  const _SosMini();
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.push(context, DepthRoute(const EmergencyScreen())),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const PulseRings(color: AppColors.rose, size: 56),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppGradients.rose,
                shape: BoxShape.circle,
                boxShadow: softShadow(AppColors.rose, 0.45),
              ),
              alignment: Alignment.center,
              child: const Text(
                'SOS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressHero extends StatelessWidget {
  final CareStore store;
  const _ProgressHero({required this.store});

  @override
  Widget build(BuildContext context) {
    final doses = store.dosesOn(DateTime.now());
    final tasks = store.tasksOn(DateTime.now());
    final dTaken = doses.where((d) => d.taken).length;
    final tDone = tasks.where((t) => t.done).length;
    final pct = store.todayProgress();
    return Tilt3D(
      maxAngle: 0.12,
      radius: 30,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4F46E5), Color(0xFF312E81), Color(0xFF1E1B4B)],
          ),
          boxShadow: softShadow(AppColors.primaryDeep, 0.4),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2DD4BF).withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'TODAY\'S CARE PLAN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        pct >= 1
                            ? 'All done — great work!'
                            : pct >= 0.5
                            ? 'You\'re doing great'
                            : 'Let\'s get started',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _stat(
                        Icons.medication_rounded,
                        '$dTaken / ${doses.length}',
                        'doses given',
                      ),
                      const SizedBox(height: 8),
                      _stat(
                        Icons.task_alt_rounded,
                        '$tDone / ${tasks.length}',
                        'tasks done',
                      ),
                    ],
                  ),
                ),
                RingProgress(
                  value: pct,
                  size: 118,
                  stroke: 12,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CountUp(
                        value: pct * 100,
                        suffix: '%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'complete',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String a, String b) => Row(
    children: [
      Icon(icon, color: const Color(0xFF5EEAD4), size: 18),
      const SizedBox(width: 8),
      Text(
        a,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 14.5,
        ),
      ),
      const SizedBox(width: 5),
      Text(
        b,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 13,
        ),
      ),
    ],
  );
}

/// Perspective PageView: neighbours rotate away in 3D.
class _PatientCarousel extends StatefulWidget {
  final CareStore store;
  const _PatientCarousel({required this.store});
  @override
  State<_PatientCarousel> createState() => _PatientCarouselState();
}

class _PatientCarouselState extends State<_PatientCarousel> {
  late final PageController _pc;

  @override
  void initState() {
    super.initState();
    final idx = widget.store.patients.indexWhere(
      (p) => p.id == widget.store.selectedPatientId,
    );
    _pc = PageController(
      viewportFraction: 0.84,
      initialPage: idx < 0 ? 0 : idx,
    );
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patients = widget.store.patients;
    if (patients.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SoftCard(
          child: Column(
            children: [
              const EmptyState(
                icon: Icons.person_add_alt_1_rounded,
                title: 'No patients yet',
                subtitle: 'Add the first person you care for.',
              ),
              GradientButton(
                label: 'Add patient',
                onTap: () => showPatientForm(context),
              ),
            ],
          ),
        ),
      );
    }
    return SizedBox(
      height: 190,
      child: PageView.builder(
        clipBehavior: Clip.none,
        controller: _pc,
        itemCount: patients.length,
        onPageChanged: (i) => widget.store.select(patients[i].id),
        itemBuilder: (context, i) => AnimatedBuilder(
          animation: _pc,
          builder: (context, child) {
            double page = _pc.initialPage.toDouble();
            if (_pc.hasClients && _pc.position.haveDimensions) {
              page = _pc.page ?? page;
            }
            final diff = (page - i).clamp(-1.0, 1.0);
            return Transform(
              alignment: diff > 0
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(diff * 0.55)
                ..scaleByDouble(
                  1 - diff.abs() * 0.1,
                  1 - diff.abs() * 0.1,
                  1,
                  1,
                ),
              child: Opacity(opacity: 1 - diff.abs() * 0.35, child: child),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: _PatientCard(patient: patients[i]),
          ),
        ),
      ),
    );
  }
}

class _PatientCard extends StatelessWidget {
  final Patient patient;
  const _PatientCard({required this.patient});
  @override
  Widget build(BuildContext context) {
    final g = AppGradients.of(patient.colorIndex);
    return Pressable(
      onTap: () => Navigator.push(
        context,
        DepthRoute(PatientDetailScreen(patientId: patient.id!)),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: g,
          borderRadius: BorderRadius.circular(28),
          boxShadow: softShadow(g.colors.last, 0.4),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -40,
                child: Icon(
                  Icons.favorite_rounded,
                  size: 170,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              Positioned(
                left: -40,
                top: -40,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PatientAvatar(patient: patient, size: 56),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patient.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${patient.age} yrs · ${patient.gender}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.water_drop_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                patient.bloodGroup,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.healing_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              patient.condition,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VitalsGrid extends StatelessWidget {
  final Patient patient;
  final CareStore store;
  const _VitalsGrid({required this.patient, required this.store});

  @override
  Widget build(BuildContext context) {
    const keys = ['bp', 'heart', 'glucose', 'spo2'];
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.98,
      ),
      itemCount: keys.length,
      itemBuilder: (context, i) {
        final meta = VitalMeta.of(keys[i]);
        final list = store.vitalsFor(patient.id!, meta.key);
        final last = list.isEmpty ? null : list.last;
        final recent = list.length > 7 ? list.sublist(list.length - 7) : list;
        return FadeSlideIn(
          delay: 300 + i * 70,
          child: VitalTile(
            meta: meta,
            vital: last,
            history: recent.map((e) => e.value).toList(),
            onTap: () => Navigator.push(
              context,
              DepthRoute(
                PatientDetailScreen(
                  patientId: patient.id!,
                  initialType: meta.key,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Glossy 3D-tilting vital card.
class VitalTile extends StatelessWidget {
  final VitalMeta meta;
  final Vital? vital;
  final List<double> history;
  final VoidCallback? onTap;
  const VitalTile({
    super.key,
    required this.meta,
    this.vital,
    this.history = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = vital == null
        ? '—'
        : meta.status(vital!.value, vital!.value2);
    return Tilt3D(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: meta.gradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: softShadow(meta.gradient.colors.last, 0.35),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              top: -18,
              child: Icon(
                meta.icon,
                size: 80,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(meta.icon, color: Colors.white, size: 18),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor(status),
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  meta.label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          vital?.display ?? '--',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        meta.unit,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 28,
                  child: Sparkline(
                    values: history,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final Patient? patient;
  const _QuickActions({this.patient});
  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        Icons.monitor_heart_rounded,
        'Vitals',
        AppGradients.rose,
        () {
          if (patient != null) showVitalForm(context, patient!.id!);
        },
      ),
      (
        Icons.medication_rounded,
        'Medicine',
        AppGradients.violet,
        () => showMedicationForm(context, patientId: patient?.id),
      ),
      (
        Icons.event_available_rounded,
        'Visit',
        AppGradients.ocean,
        () => showAppointmentForm(context),
      ),
      (
        Icons.add_task_rounded,
        'Task',
        AppGradients.teal,
        () => showTaskForm(context),
      ),
    ];
    return Row(
      children: [
        for (final a in actions)
          Expanded(
            child: Pressable(
              onTap: a.$4,
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: softShadow(a.$3.colors.last, 0.14),
                    ),
                    child: Center(
                      child: IconTile(icon: a.$1, gradient: a.$3, size: 44),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    a.$2,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _NextUp extends StatelessWidget {
  final CareStore store;
  const _NextUp({required this.store});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final pending = store.dosesOn(now).where((d) => !d.taken).toList();
    DoseItem? next;
    for (final d in pending) {
      if (d.minutes >= nowMin - 60) {
        next = d;
        break;
      }
    }
    next ??= pending.isEmpty ? null : pending.first;
    final appt = store.upcoming.isEmpty ? null : store.upcoming.first;

    return Column(
      children: [
        const SectionHeader('Coming up'),
        if (next != null) _doseCard(context, next),
        if (next != null && appt != null) const SizedBox(height: 14),
        if (appt != null) _apptCard(context, appt),
        if (next == null && appt == null)
          const SoftCard(
            child: EmptyState(
              icon: Icons.celebration_rounded,
              title: 'Nothing pending',
              subtitle: 'All doses and visits are taken care of.',
            ),
          ),
      ],
    );
  }

  Widget _doseCard(BuildContext context, DoseItem d) {
    final p = store.patient(d.med.patientId);
    final g = AppGradients.of(d.med.colorIndex);
    return SoftCard(
      shadow: g.colors.last,
      child: Row(
        children: [
          _Pill3D(gradient: g),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NEXT DOSE · ${fmtTime(d.time)}', style: T.tiny),
                const SizedBox(height: 3),
                Text(d.med.name, style: T.h3),
                Text('${d.med.dosage} · ${p?.firstName ?? ''}', style: T.sub),
              ],
            ),
          ),
          Pressable(
            onTap: () async {
              await store.toggleDose(d, DateTime.now());
              if (context.mounted) {
                toast(context, '${d.med.name} marked as given');
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: AppGradients.mint,
                borderRadius: BorderRadius.circular(14),
                boxShadow: softShadow(AppColors.green, 0.3),
              ),
              child: const Text(
                'Give',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _apptCard(BuildContext context, Appointment a) {
    final p = store.patient(a.patientId);
    return SoftCard(
      shadow: AppColors.sky,
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              gradient: AppGradients.ocean,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('MMM').format(a.dateTime).toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${a.dateTime.day}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'APPOINTMENT · ${DateFormat('h:mm a').format(a.dateTime)}',
                  style: T.tiny,
                ),
                const SizedBox(height: 3),
                Text(a.doctor, style: T.h3),
                Text(
                  '${a.specialty} · ${p?.firstName ?? ''}',
                  style: T.sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.arrow_forward_rounded,
            bg: AppColors.sky.withValues(alpha: 0.1),
            color: AppColors.sky,
            onTap: () => HomeShell.of(context)?.go(3),
          ),
        ],
      ),
    );
  }
}

/// A capsule drawn with a 3D bevel, gently rocking.
class _Pill3D extends StatelessWidget {
  final LinearGradient gradient;
  const _Pill3D({required this.gradient});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -0.6, end: -0.35),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.elasticOut,
      builder: (_, a, child) => Transform.rotate(angle: a, child: child),
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: gradient.colors.first.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Container(
          width: 20,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: gradient.colors.last.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(2, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(gradient: gradient),
                  ),
                ),
                Expanded(child: Container(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

double degToRad(double d) => d * math.pi / 180;
