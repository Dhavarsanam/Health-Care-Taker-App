import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import 'forms.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _tab = 0; // 0 tasks, 1 appointments

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    final top = MediaQuery.of(context).padding.top;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: EdgeInsets.fromLTRB(20, top + 12, 20, 130),
          children: [
            FadeSlideIn(
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PLAN THE DAY', style: T.tiny),
                        SizedBox(height: 4),
                        Text('Schedule', style: T.h1),
                      ],
                    ),
                  ),
                  GradientButton(
                    label: _tab == 0 ? 'Task' : 'Visit',
                    icon: Icons.add_rounded,
                    expand: false,
                    gradient: _tab == 0
                        ? AppGradients.teal
                        : AppGradients.ocean,
                    onTap: () => _tab == 0
                        ? showTaskForm(context)
                        : showAppointmentForm(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: 60,
              child: _Segmented(
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0.05, 0),
                    end: Offset.zero,
                  ).animate(a),
                  child: c,
                ),
              ),
              child: _tab == 0
                  ? _TasksView(key: const ValueKey('t'), store: store)
                  : _ApptView(key: const ValueKey('a'), store: store),
            ),
          ],
        );
      },
    );
  }
}

class _Segmented extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _Segmented({required this.index, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: softShadow(AppColors.primary, 0.08),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            alignment: index == 0
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  gradient: index == 0 ? AppGradients.teal : AppGradients.ocean,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: softShadow(
                    index == 0 ? AppColors.teal : AppColors.sky,
                    0.35,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, label, icon) in [
                (0, 'Daily tasks', Icons.checklist_rounded),
                (1, 'Appointments', Icons.event_rounded),
              ])
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(i);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: index == i ? Colors.white : AppColors.sub,
                        ),
                        const SizedBox(width: 6),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 250),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: index == i ? Colors.white : AppColors.sub,
                          ),
                          child: Text(label),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- tasks
class _TasksView extends StatefulWidget {
  final CareStore store;
  const _TasksView({super.key, required this.store});
  @override
  State<_TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<_TasksView> {
  DateTime _day = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final tasks = store.tasksOn(_day);
    final done = tasks.where((t) => t.done).length;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (label, offset) in [
              ('Yesterday', -1),
              ('Today', 0),
              ('Tomorrow', 1),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Pressable(
                    onTap: () => setState(
                      () => _day = DateTime(
                        now.year,
                        now.month,
                        now.day + offset,
                      ),
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            DateUtils.isSameDay(
                              _day,
                              now.add(Duration(days: offset)),
                            )
                            ? AppColors.ink
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color:
                              DateUtils.isSameDay(
                                _day,
                                now.add(Duration(days: offset)),
                              )
                              ? Colors.white
                              : AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SoftCard(
          shadow: AppColors.teal,
          child: Row(
            children: [
              IconTile(
                icon: Icons.emoji_events_rounded,
                gradient: AppGradients.teal,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$done of ${tasks.length} completed', style: T.h3),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          end: tasks.isEmpty ? 0 : done / tasks.length,
                        ),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 9,
                          backgroundColor: AppColors.teal.withValues(
                            alpha: 0.12,
                          ),
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.teal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (tasks.isEmpty)
          const EmptyState(
            icon: Icons.checklist_rtl_rounded,
            title: 'No tasks for this day',
            subtitle: 'Add caregiving activities like meals, bathing or walks.',
          ),
        for (var i = 0; i < tasks.length; i++)
          FadeSlideIn(
            key: ValueKey('task-${tasks[i].id}'),
            delay: i * 50,
            child: _TaskTile(task: tasks[i], store: store),
          ),
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  final CareTask task;
  final CareStore store;
  const _TaskTile({required this.task, required this.store});

  @override
  Widget build(BuildContext context) {
    final p = store.patient(task.patientId);
    final prColor = [
      AppColors.sky,
      AppColors.amber,
      AppColors.rose,
    ][task.priority.clamp(0, 2)];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey('td${task.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => store.deleteTask(task.id!),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            gradient: AppGradients.rose,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        child: Pressable(
          scale: 0.98,
          onTap: () {
            HapticFeedback.mediumImpact();
            store.toggleTask(task);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: task.done ? const Color(0xFFF0FDFA) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: softShadow(AppColors.teal, task.done ? 0.03 : 0.1),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: task.done ? AppGradients.teal : null,
                    borderRadius: BorderRadius.circular(10),
                    border: task.done
                        ? null
                        : Border.all(color: AppColors.line, width: 2),
                  ),
                  child: task.done
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 20,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: T.h3.copyWith(
                          fontSize: 15.5,
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.done ? AppColors.sub : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            taskIcon(task.category),
                            size: 14,
                            color: AppColors.sub,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${task.category} · ${fmtTime(task.time)}${p == null ? '' : ' · ${p.firstName}'}',
                              style: T.sub,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: prColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- appointments
class _ApptView extends StatelessWidget {
  final CareStore store;
  const _ApptView({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final upcoming = store.upcoming;
    final past = store.appointments.where((a) => !upcoming.contains(a)).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Upcoming'),
        if (upcoming.isEmpty)
          const EmptyState(
            icon: Icons.event_available_rounded,
            title: 'No upcoming visits',
            subtitle: 'Book an appointment to get reminders.',
          ),
        for (var i = 0; i < upcoming.length; i++)
          FadeSlideIn(
            delay: i * 70,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ApptCard(
                appt: upcoming[i],
                store: store,
                highlight: i == 0,
              ),
            ),
          ),
        if (past.isNotEmpty) ...[
          const SizedBox(height: 8),
          const SectionHeader('History'),
          for (final a in past)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ApptCard(appt: a, store: store),
            ),
        ],
      ],
    );
  }
}

class _ApptCard extends StatelessWidget {
  final Appointment appt;
  final CareStore store;
  final bool highlight;
  const _ApptCard({
    required this.appt,
    required this.store,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = store.patient(appt.patientId);
    final isPast =
        appt.status != 'upcoming' || appt.dateTime.isBefore(DateTime.now());
    final days = DateUtils.dateOnly(
      appt.dateTime,
    ).difference(DateUtils.dateOnly(DateTime.now())).inDays;
    final when = days == 0
        ? 'Today'
        : days == 1
        ? 'Tomorrow'
        : days > 1
        ? 'In $days days'
        : DateFormat('d MMM').format(appt.dateTime);
    final statusLabel = appt.status == 'cancelled'
        ? 'Cancelled'
        : appt.status == 'done'
        ? 'Completed'
        : when;
    final statusC = appt.status == 'cancelled'
        ? AppColors.rose
        : appt.status == 'done'
        ? AppColors.green
        : AppColors.sky;

    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: highlight ? AppGradients.ocean : null,
        color: highlight ? null : Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: softShadow(AppColors.sky, highlight ? 0.35 : 0.08),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _DateCube(
                date: appt.dateTime,
                light: highlight,
                faded: isPast && !highlight,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appt.doctor,
                      style: T.h3.copyWith(
                        color: highlight ? Colors.white : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appt.specialty,
                      style: T.sub.copyWith(
                        color: highlight
                            ? Colors.white.withValues(alpha: 0.85)
                            : AppColors.sub,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: highlight
                            ? Colors.white.withValues(alpha: 0.22)
                            : statusC.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: highlight ? Colors.white : statusC,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: highlight ? Colors.white : AppColors.sub,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onSelected: (v) async {
                  if (v == 'delete') {
                    if (await confirmDialog(
                      context,
                      'Delete appointment?',
                      'This visit will be removed from the schedule.',
                    )) {
                      await store.deleteAppointment(appt.id!);
                    }
                  } else {
                    await store.setAppointmentStatus(appt, v);
                    if (context.mounted) {
                      toast(
                        context,
                        v == 'done'
                            ? 'Marked as completed'
                            : 'Appointment updated',
                      );
                    }
                  }
                },
                itemBuilder: (_) => [
                  if (appt.status != 'done')
                    const PopupMenuItem(
                      value: 'done',
                      child: Text('Mark completed'),
                    ),
                  if (appt.status != 'upcoming')
                    const PopupMenuItem(
                      value: 'upcoming',
                      child: Text('Set as upcoming'),
                    ),
                  if (appt.status == 'upcoming')
                    const PopupMenuItem(
                      value: 'cancelled',
                      child: Text('Cancel visit'),
                    ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: highlight
                  ? Colors.white.withValues(alpha: 0.15)
                  : const Color(0xFFF5F6FB),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _line(
                  Icons.schedule_rounded,
                  DateFormat('EEEE · h:mm a').format(appt.dateTime),
                ),
                const SizedBox(height: 6),
                _line(Icons.location_on_rounded, appt.location),
                const SizedBox(height: 6),
                _line(Icons.person_rounded, p?.name ?? 'Unknown patient'),
                if (appt.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _line(Icons.notes_rounded, appt.notes),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    return Opacity(
      opacity: appt.status == 'cancelled' ? 0.6 : 1,
      child: highlight ? Tilt3D(maxAngle: 0.1, child: card) : card,
    );
  }

  Widget _line(IconData i, String t) => Row(
    children: [
      Icon(i, size: 16, color: highlight ? Colors.white : AppColors.sky),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          t,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: highlight ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    ],
  );
}

/// Calendar block with a 3D-ish top "binding".
class _DateCube extends StatelessWidget {
  final DateTime date;
  final bool light;
  final bool faded;
  const _DateCube({required this.date, this.light = false, this.faded = false});
  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.003)
        ..rotateX(0.18)
        ..rotateY(-0.18),
      child: Container(
        width: 60,
        height: 66,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(4, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              height: 22,
              decoration: BoxDecoration(
                gradient: faded
                    ? null
                    : (light ? AppGradients.night : AppGradients.ocean),
                color: faded ? AppColors.sub : null,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                DateFormat('MMM').format(date).toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  '${date.day}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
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
