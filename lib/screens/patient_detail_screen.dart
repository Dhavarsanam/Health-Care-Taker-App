import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/painters.dart';
import 'forms.dart';

class PatientDetailScreen extends StatefulWidget {
  final int patientId;
  final String initialType;
  const PatientDetailScreen({
    super.key,
    required this.patientId,
    this.initialType = 'bp',
  });

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  late String _type = widget.initialType;

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = store.patient(widget.patientId);
        if (p == null) return const Scaffold();
        final g = AppGradients.of(p.colorIndex);
        final meta = VitalMeta.of(_type);
        final readings = store.vitalsFor(p.id!, _type);
        final recent = readings.length > 10
            ? readings.sublist(readings.length - 10)
            : readings;

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showVitalForm(context, p.id!, type: _type),
            backgroundColor: g.colors.last,
            foregroundColor: Colors.white,
            elevation: 8,
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Record',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: AuroraBackground(
            colors: [
              g.colors.first,
              g.colors.last,
              AppColors.teal,
              AppColors.primary,
            ],
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: 300,
                  pinned: true,
                  stretch: true,
                  centerTitle: true,
                  title: _CollapsedTitle(name: p.name),
                  backgroundColor: g.colors.last,
                  foregroundColor: Colors.white,
                  leading: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _GlassIcon(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  actions: [
                    _GlassIcon(
                      icon: Icons.edit_rounded,
                      onTap: () => showPatientForm(context, patient: p),
                    ),
                    const SizedBox(width: 8),
                    _GlassIcon(
                      icon: Icons.delete_outline_rounded,
                      onTap: () async {
                        if (await confirmDialog(
                          context,
                          'Remove ${p.firstName}?',
                          'All vitals, medicines and appointments for this patient will be deleted from this device.',
                        )) {
                          await store.deletePatient(p.id!);
                          if (context.mounted) Navigator.pop(context);
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    stretchModes: const [
                      StretchMode.zoomBackground,
                      StretchMode.blurBackground,
                    ],
                    background: _Header(patient: p, gradient: g),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
                  sliver: SliverList.list(
                    children: [
                      FadeSlideIn(child: _InfoRow(patient: p)),
                      if (p.notes.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        FadeSlideIn(
                          delay: 60,
                          child: SoftCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                IconTile(
                                  icon: Icons.sticky_note_2_rounded,
                                  gradient: AppGradients.sunset,
                                  size: 38,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text('CARE NOTES', style: T.tiny),
                                      const SizedBox(height: 4),
                                      Text(p.notes, style: T.body),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      const SectionHeader('Health trends'),
                      SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          itemCount: VitalMeta.all.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final m = VitalMeta.all[i];
                            final sel = m.key == _type;
                            return Pressable(
                              onTap: () => setState(() => _type = m.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  gradient: sel ? m.gradient : null,
                                  color: sel ? null : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: softShadow(
                                    m.gradient.colors.last,
                                    sel ? 0.3 : 0.06,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      m.icon,
                                      size: 18,
                                      color: sel
                                          ? Colors.white
                                          : m.gradient.colors.last,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      m.label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: sel
                                            ? Colors.white
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: _TrendCard(
                          key: ValueKey(_type),
                          meta: meta,
                          readings: recent,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionHeader(
                        'Recent readings',
                        action: '+ Add',
                        onAction: () =>
                            showVitalForm(context, p.id!, type: _type),
                      ),
                      if (readings.isEmpty)
                        EmptyState(
                          icon: meta.icon,
                          title: 'No ${meta.label.toLowerCase()} readings',
                          subtitle: 'Tap Record to log the first one.',
                        ),
                      for (final v in readings.reversed.take(8))
                        _ReadingTile(key: ValueKey(v.id), vital: v, meta: meta),
                      const SizedBox(height: 18),
                      SectionHeader(
                        'Medications',
                        action: '+ Add',
                        onAction: () =>
                            showMedicationForm(context, patientId: p.id),
                      ),
                      if (store.medsFor(p.id).isEmpty)
                        const EmptyState(
                          icon: Icons.medication_outlined,
                          title: 'No medicines',
                          subtitle: 'Add prescriptions to get reminders.',
                        ),
                      for (final m in store.medsFor(p.id))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SoftCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                IconTile(
                                  icon: Icons.medication_rounded,
                                  gradient: AppGradients.of(m.colorIndex),
                                  size: 42,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(m.name, style: T.h3),
                                      Text(
                                        '${m.dosage} · ${m.times.map(fmtTime).join(', ')}',
                                        style: T.sub,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GlassIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _GlassIcon({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Patient patient;
  final LinearGradient gradient;
  const _Header({required this.patient, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Stack(
        children: [
          // decorative orbit rings for depth
          for (var i = 0; i < 3; i++)
            Positioned(
              right: -80.0 + i * 30,
              top: -60.0 + i * 30,
              child: Container(
                width: 260 - i * 60.0,
                height: 260 - i * 60.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PatientAvatar(patient: patient, size: 96),
                    const SizedBox(height: 14),
                    Text(
                      patient.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        patient.condition,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final Patient patient;
  const _InfoRow({required this.patient});
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.cake_rounded, '${patient.age} yrs', 'Age', AppGradients.primary),
      (
        Icons.water_drop_rounded,
        patient.bloodGroup,
        'Blood',
        AppGradients.rose,
      ),
      (
        Icons.warning_amber_rounded,
        patient.allergies.isEmpty ? 'None' : patient.allergies,
        'Allergy',
        AppGradients.sunset,
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Tilt3D(
              radius: 20,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: softShadow(items[i].$4.colors.last, 0.12),
                ),
                child: Column(
                  children: [
                    IconTile(
                      icon: items[i].$1,
                      gradient: items[i].$4,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(items[i].$3, style: T.tiny),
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

class _TrendCard extends StatelessWidget {
  final VitalMeta meta;
  final List<Vital> readings;
  const _TrendCard({super.key, required this.meta, required this.readings});

  @override
  Widget build(BuildContext context) {
    final vals = readings.map((e) => e.value).toList();
    final vals2 = meta.dual
        ? readings.map((e) => e.value2 ?? e.value).toList()
        : null;
    final last = readings.isEmpty ? null : readings.last;
    final avg = vals.isEmpty ? 0.0 : vals.reduce((a, b) => a + b) / vals.length;
    final minV = vals.isEmpty ? 0.0 : vals.reduce(math.min);
    final maxV = vals.isEmpty ? 0.0 : vals.reduce(math.max);
    final status = last == null ? '—' : meta.status(last.value, last.value2);
    final decimals = meta.key == 'temp' || meta.key == 'weight' ? 1 : 0;

    return SoftCard(
      shadow: meta.gradient.colors.last,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(icon: meta.icon, gradient: meta.gradient, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LATEST ${meta.label.toUpperCase()}', style: T.tiny),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          last?.display ?? '--',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(meta.unit, style: T.sub),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor(status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor(status),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          VitalChart(
            values: vals,
            values2: vals2,
            labels: readings
                .map((e) => DateFormat('d/M').format(e.recordedAt))
                .toList(),
            colors: meta.gradient.colors,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat('Min', minV.toStringAsFixed(decimals)),
              _stat('Avg', avg.toStringAsFixed(decimals)),
              _stat('Max', maxV.toStringAsFixed(decimals)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String l, String v) => Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6FB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(l.toUpperCase(), style: T.tiny),
          const SizedBox(height: 2),
          Text(
            v,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
        ],
      ),
    ),
  );
}

class _ReadingTile extends StatelessWidget {
  final Vital vital;
  final VitalMeta meta;
  const _ReadingTile({super.key, required this.vital, required this.meta});
  @override
  Widget build(BuildContext context) {
    final s = meta.status(vital.value, vital.value2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('v${vital.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            gradient: AppGradients.rose,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        onDismissed: (_) => CareStore.I.deleteVital(vital.id!),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: softShadow(AppColors.primary, 0.05),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor(s),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vital.display} ${meta.unit}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      DateFormat(
                            'EEE, d MMM · h:mm a',
                          ).format(vital.recordedAt) +
                          (vital.note.isEmpty ? '' : ' · ${vital.note}'),
                      style: T.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                s,
                style: TextStyle(
                  color: statusColor(s),
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Patient name that fades in only once the header has collapsed.
class _CollapsedTitle extends StatelessWidget {
  final String name;
  const _CollapsedTitle({required this.name});
  @override
  Widget build(BuildContext context) {
    final s = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    var t = 1.0;
    if (s != null && s.maxExtent > s.minExtent) {
      t =
          1 -
          ((s.currentExtent - s.minExtent) / (s.maxExtent - s.minExtent)).clamp(
            0.0,
            1.0,
          );
    }
    return Opacity(
      opacity: ((t - 0.75) * 4).clamp(0.0, 1.0),
      child: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }
}
