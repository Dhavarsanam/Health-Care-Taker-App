import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import 'forms.dart';
import 'patient_detail_screen.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});
  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    final top = MediaQuery.of(context).padding.top;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.patients
            .where(
              (p) =>
                  p.name.toLowerCase().contains(_q.toLowerCase()) ||
                  p.condition.toLowerCase().contains(_q.toLowerCase()),
            )
            .toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(20, top + 12, 20, 130),
          children: [
            FadeSlideIn(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('CARE CIRCLE', style: T.tiny),
                        const SizedBox(height: 4),
                        const Text('Patients', style: T.h1),
                      ],
                    ),
                  ),
                  GradientButton(
                    label: 'Add',
                    icon: Icons.add_rounded,
                    expand: false,
                    onTap: () => showPatientForm(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: 60,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                radius: 20,
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  decoration: const InputDecoration(
                    hintText: 'Search name or condition',
                    prefixIcon: Icon(Icons.search_rounded),
                    fillColor: Colors.transparent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(delay: 100, child: _Summary(store: store)),
            const SizedBox(height: 22),
            if (list.isEmpty)
              const EmptyState(
                icon: Icons.person_search_rounded,
                title: 'No patients found',
                subtitle: 'Try another search or add a new patient.',
              ),
            for (var i = 0; i < list.length; i++)
              FadeSlideIn(
                delay: 140 + i * 80,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _PatientRow(patient: list[i], store: store),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  final CareStore store;
  const _Summary({required this.store});
  @override
  Widget build(BuildContext context) {
    final items = [
      (
        '${store.patients.length}',
        'Patients',
        AppGradients.primary,
        Icons.people_alt_rounded,
      ),
      (
        '${store.medsFor(null).length}',
        'Medicines',
        AppGradients.violet,
        Icons.medication_rounded,
      ),
      (
        '${store.upcoming.length}',
        'Visits',
        AppGradients.ocean,
        Icons.event_rounded,
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: Tilt3D(
              radius: 22,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: softShadow(items[i].$3.colors.last, 0.12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconTile(
                      icon: items[i].$4,
                      gradient: items[i].$3,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    CountUp(
                      value: double.parse(items[i].$1),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(items[i].$2, style: T.sub),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PatientRow extends StatelessWidget {
  final Patient patient;
  final CareStore store;
  const _PatientRow({required this.patient, required this.store});

  @override
  Widget build(BuildContext context) {
    final bp = store.latestVital(patient.id!, 'bp');
    final hr = store.latestVital(patient.id!, 'heart');
    final meds = store.medsFor(patient.id).length;
    final g = AppGradients.of(patient.colorIndex);
    return Tilt3D(
      maxAngle: 0.1,
      onTap: () => Navigator.push(
        context,
        DepthRoute(PatientDetailScreen(patientId: patient.id!)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: softShadow(g.colors.last, 0.14),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Column(
            children: [
              Container(height: 5, decoration: BoxDecoration(gradient: g)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        PatientAvatar(patient: patient, size: 58),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(patient.name, style: T.h3),
                              const SizedBox(height: 3),
                              Text(
                                '${patient.age} yrs · ${patient.gender} · ${patient.bloodGroup}',
                                style: T.sub,
                              ),
                            ],
                          ),
                        ),
                        if (store.selectedPatientId == patient.id)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Active',
                              style: TextStyle(
                                color: AppColors.green,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: g.colors.first.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.healing_rounded,
                            size: 16,
                            color: g.colors.last,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              patient.condition,
                              style: TextStyle(
                                color: g.colors.last,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _metric(
                          Icons.bloodtype_rounded,
                          bp?.display ?? '--',
                          'BP',
                          AppColors.rose,
                        ),
                        _metric(
                          Icons.favorite_rounded,
                          hr?.display ?? '--',
                          'BPM',
                          AppColors.violet,
                        ),
                        _metric(
                          Icons.medication_rounded,
                          '$meds',
                          'Meds',
                          AppColors.primary,
                        ),
                      ],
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

  Widget _metric(IconData i, String v, String l, Color c) => Expanded(
    child: Row(
      children: [
        Icon(i, size: 18, color: c),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            v,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
        ),
        const SizedBox(width: 3),
        Text(l, style: T.tiny),
      ],
    ),
  );
}
