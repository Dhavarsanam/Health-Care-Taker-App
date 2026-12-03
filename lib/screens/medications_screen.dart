import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/painters.dart';
import 'forms.dart';

class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});
  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  int? _pid;
  DateTime _day = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    final top = MediaQuery.of(context).padding.top;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final doses = store.dosesOn(_day, patientId: _pid);
        final taken = doses.where((d) => d.taken).length;
        final isFuture = dayKey(_day).compareTo(dayKey(DateTime.now())) > 0;
        return ListView(
          padding: EdgeInsets.fromLTRB(0, top + 12, 0, 130),
          children: [
            FadeSlideIn(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PILL ORGANISER', style: T.tiny),
                          SizedBox(height: 4),
                          Text('Medications', style: T.h1),
                        ],
                      ),
                    ),
                    GradientButton(
                      label: 'Add',
                      icon: Icons.add_rounded,
                      expand: false,
                      gradient: AppGradients.violet,
                      onTap: () => showMedicationForm(context, patientId: _pid),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: 60,
              child: PatientSelector(
                selectedId: _pid,
                onChanged: (v) => setState(() => _pid = v),
              ),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: 100,
              child: _WeekStrip(
                day: _day,
                onPick: (d) => setState(() => _day = d),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: 140,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Tilt3D(
                  maxAngle: 0.1,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppGradients.violet,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: softShadow(AppColors.violet, 0.4),
                    ),
                    child: Row(
                      children: [
                        RingProgress(
                          value: doses.isEmpty ? 0 : taken / doses.length,
                          size: 86,
                          stroke: 9,
                          colors: const [Colors.white, Color(0xFFFDE68A)],
                          center: Text(
                            '$taken/${doses.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateUtils.isSameDay(_day, DateTime.now())
                                    ? 'Today\'s doses'
                                    : DateFormat('EEEE, d MMM').format(_day),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                doses.isEmpty
                                    ? 'No doses scheduled'
                                    : taken == doses.length
                                    ? 'Every dose given. Wonderful!'
                                    : '${doses.length - taken} dose${doses.length - taken == 1 ? '' : 's'} remaining',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SectionHeader('Dose timeline'),
            ),
            if (doses.isEmpty)
              const EmptyState(
                icon: Icons.medication_outlined,
                title: 'No medicines scheduled',
                subtitle: 'Tap Add to create a medication reminder.',
              ),
            for (var i = 0; i < doses.length; i++)
              FadeSlideIn(
                delay: 180 + i * 60,
                child: _DoseRow(
                  dose: doses[i],
                  isLast: i == doses.length - 1,
                  locked: isFuture,
                  onToggle: () async {
                    HapticFeedback.mediumImpact();
                    await store.toggleDose(doses[i], _day);
                  },
                ),
              ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SectionHeader(
                'All prescriptions (${store.medsFor(_pid).length})',
              ),
            ),
            for (final m in store.medsFor(_pid))
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Dismissible(
                  key: ValueKey('m${m.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => confirmDialog(
                    context,
                    'Delete ${m.name}?',
                    'Its reminders and history will be removed.',
                  ),
                  onDismissed: (_) => store.deleteMedication(m.id!),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(
                      gradient: AppGradients.rose,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.delete_rounded,
                      color: Colors.white,
                    ),
                  ),
                  child: SoftCard(
                    padding: const EdgeInsets.all(14),
                    radius: 22,
                    child: Row(
                      children: [
                        IconTile(
                          icon: Icons.medication_rounded,
                          gradient: AppGradients.of(m.colorIndex),
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name, style: T.h3),
                              Text(
                                '${m.dosage} · ${store.patient(m.patientId)?.firstName ?? ''}',
                                style: T.sub,
                              ),
                              if (m.instructions.isNotEmpty)
                                Text(
                                  m.instructions,
                                  style: T.sub.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final t in m.times)
                              Text(
                                fmtTime(t),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (store.medsFor(_pid).isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Center(
                  child: Text(
                    'Swipe left on a prescription to delete',
                    style: T.tiny,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WeekStrip extends StatelessWidget {
  final DateTime day;
  final ValueChanged<DateTime> onPick;
  const _WeekStrip({required this.day, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = [
      for (var i = -3; i <= 3; i++) DateTime(now.year, now.month, now.day + i),
    ];
    return SizedBox(
      height: 84,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final d = days[i];
          final sel = DateUtils.isSameDay(d, day);
          final isToday = DateUtils.isSameDay(d, now);
          return Pressable(
            onTap: () => onPick(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: 58,
              decoration: BoxDecoration(
                gradient: sel ? AppGradients.primary : null,
                color: sel ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: softShadow(AppColors.primary, sel ? 0.35 : 0.06),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(d).toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white70 : AppColors.sub,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: sel ? Colors.white : AppColors.ink,
                    ),
                  ),
                  if (isToday)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: sel ? Colors.white : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DoseRow extends StatelessWidget {
  final DoseItem dose;
  final bool isLast;
  final bool locked;
  final VoidCallback onToggle;
  const _DoseRow({
    required this.dose,
    required this.isLast,
    required this.locked,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final g = AppGradients.of(dose.med.colorIndex);
    final p = CareStore.I.patient(dose.med.patientId);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 62,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Text(
                  fmtTime(dose.time),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            Column(
              children: [
                const SizedBox(height: 18),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: dose.taken ? AppGradients.mint : null,
                    color: dose.taken ? null : Colors.white,
                    border: Border.all(
                      color: dose.taken ? AppColors.green : AppColors.line,
                      width: 3,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.3),
                            AppColors.primary.withValues(alpha: 0.05),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: dose.taken ? const Color(0xFFF0FDF4) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: dose.taken
                          ? AppColors.green.withValues(alpha: 0.3)
                          : Colors.transparent,
                    ),
                    boxShadow: softShadow(
                      g.colors.last,
                      dose.taken ? 0.04 : 0.12,
                    ),
                  ),
                  child: Row(
                    children: [
                      IconTile(
                        icon: Icons.medication_rounded,
                        gradient: g,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dose.med.name,
                              style: T.h3.copyWith(
                                decoration: dose.taken
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: dose.taken
                                    ? AppColors.sub
                                    : AppColors.ink,
                              ),
                            ),
                            Text(
                              '${dose.med.dosage} · ${p?.firstName ?? ''}',
                              style: T.sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Pressable(
                        onTap: locked ? null : onToggle,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: dose.taken ? AppGradients.mint : null,
                            color: dose.taken ? null : const Color(0xFFF1F3FA),
                            boxShadow: dose.taken
                                ? softShadow(AppColors.green, 0.4)
                                : null,
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (c, a) =>
                                ScaleTransition(scale: a, child: c),
                            child: Icon(
                              dose.taken
                                  ? Icons.check_rounded
                                  : locked
                                  ? Icons.lock_clock_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              key: ValueKey('${dose.taken}$locked'),
                              color: dose.taken ? Colors.white : AppColors.sub,
                            ),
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
      ),
    );
  }
}
