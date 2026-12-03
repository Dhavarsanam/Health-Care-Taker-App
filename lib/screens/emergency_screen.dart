import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/painters.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});
  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2200),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) _trigger('SOS');
      });
  bool _sent = false;
  String _type = 'SOS';

  Future<void> _trigger(String type) async {
    HapticFeedback.heavyImpact();
    await CareStore.I.logAlert(type, note: 'Triggered from emergency screen');
    if (!mounted) return;
    setState(() {
      _sent = true;
      _type = type;
    });
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A0B1E),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3B0A1E), Color(0xFF1E1B4B), Color(0xFF0F0A1F)],
            ),
          ),
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final p = store.selected;
              final emergency = store.contacts
                  .where((c) => c.isEmergency)
                  .toList();
              return ListView(
                padding: EdgeInsets.fromLTRB(20, top + 8, 20, 40),
                children: [
                  Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back_rounded,
                        color: Colors.white,
                        bg: Colors.white.withValues(alpha: 0.12),
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Emergency',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    transitionBuilder: (c, a) => ScaleTransition(
                      scale: Tween(begin: 0.8, end: 1.0).animate(
                        CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                      ),
                      child: FadeTransition(opacity: a, child: c),
                    ),
                    child: _sent ? _sentView(emergency) : _sosButton(),
                  ),
                  const SizedBox(height: 8),
                  if (!_sent) ...[
                    Text(
                      'Or report a specific emergency',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final (icon, label) in [
                          (Icons.personal_injury_rounded, 'Fall'),
                          (Icons.air_rounded, 'Breathing'),
                          (Icons.monitor_heart_rounded, 'Chest pain'),
                          (Icons.psychology_alt_rounded, 'Confusion'),
                        ])
                          Expanded(
                            child: Pressable(
                              onTap: () => _trigger(label),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(icon, color: const Color(0xFFFDA4AF)),
                                    const SizedBox(height: 6),
                                    Text(
                                      label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 28),
                  if (p != null) ...[
                    _label('Medical ID · tap to flip'),
                    FlipCard(front: _idFront(p), back: _idBack(p, store)),
                    const SizedBox(height: 26),
                  ],
                  _label('Emergency contacts'),
                  for (final c in emergency)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Avatar(
                              initials: c.initials,
                              colorIndex: c.colorIndex,
                              size: 46,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                  Text(
                                    '${c.role} · ${c.phone}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CircleIconButton(
                              icon: Icons.call_rounded,
                              color: Colors.white,
                              bg: AppColors.green,
                              onTap: () => toast(
                                context,
                                'Calling ${c.name} (${c.phone})…',
                                icon: Icons.call_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (store.alerts.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _label('Recent alerts'),
                    for (final a in store.alerts.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              color: Color(0xFFFDA4AF),
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${a.type} · ${store.patient(a.patientId)?.firstName ?? 'Unknown'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              DateFormat('d MMM, h:mm a').format(a.createdAt),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12, left: 2),
    child: Text(
      t.toUpperCase(),
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.55),
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    ),
  );

  Widget _sosButton() {
    return Column(
      key: const ValueKey('sos'),
      children: [
        SizedBox(
          height: 300,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const PulseRings(color: AppColors.rose, size: 300),
              AnimatedBuilder(
                animation: _hold,
                builder: (_, _) => RingProgress(
                  value: _hold.value,
                  size: 214,
                  stroke: 8,
                  colors: const [Color(0xFFFFE4E6), Colors.white],
                  track: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              GestureDetector(
                onLongPressStart: (_) {
                  HapticFeedback.mediumImpact();
                  _hold.forward(from: 0);
                },
                onLongPressEnd: (_) {
                  if (_hold.status != AnimationStatus.completed) {
                    _hold.reverse();
                  }
                },
                child: AnimatedBuilder(
                  animation: _hold,
                  builder: (_, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateX(0.25 * _hold.value),
                    child: Transform.scale(
                      scale: 1 - 0.06 * _hold.value,
                      child: child,
                    ),
                  ),
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        center: Alignment(-0.3, -0.4),
                        colors: [
                          Color(0xFFFF8FA3),
                          Color(0xFFF43F5E),
                          Color(0xFF9F1239),
                        ],
                        stops: [0, 0.55, 1],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.rose.withValues(alpha: 0.6),
                          blurRadius: 50,
                          spreadRadius: 4,
                        ),
                        const BoxShadow(
                          color: Color(0xFF4C0519),
                          blurRadius: 0,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'SOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 46,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          'HOLD 2 SEC',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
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
        Text(
          'Press and hold to raise an emergency alert',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _sentView(List<Contact> contacts) {
    return Container(
      key: const ValueKey('sent'),
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                gradient: AppGradients.mint,
                shape: BoxShape.circle,
                boxShadow: softShadow(AppColors.green, 0.6),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 52,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$_type alert raised',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Alert saved to the log. Call your emergency contacts below for immediate help.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < contacts.length; i++)
            FadeSlideIn(
              delay: 300 + i * 200,
              offset: const Offset(0.2, 0),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      color: Color(0xFF5EEAD4),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        contacts[i].name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      'Ready to call',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () {
              _hold.reset();
              setState(() => _sent = false);
            },
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            label: const Text(
              "I'm safe now — reset",
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _idFront(Patient p) => Container(
    height: 200,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF6B8B), Color(0xFFBE123C), Color(0xFF881337)],
      ),
      borderRadius: BorderRadius.circular(26),
      boxShadow: softShadow(AppColors.rose, 0.4),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -10,
          top: -10,
          child: Icon(
            Icons.health_and_safety_outlined,
            size: 110,
            color: Colors.white.withValues(alpha: 0.12),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MEDICAL ID',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                PatientAvatar(patient: p, size: 54, hero: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${p.age} yrs · ${p.gender}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _idChip('Blood', p.bloodGroup),
                const SizedBox(width: 8),
                Expanded(
                  child: _idChip(
                    'Allergy',
                    p.allergies.isEmpty ? 'None' : p.allergies,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  Widget _idBack(Patient p, CareStore store) => Container(
    height: 200,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: AppGradients.night,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CONDITIONS & MEDICINES',
          style: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          p.condition,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in store.medsFor(p.id))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    m.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _idChip(String l, String v) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      '$l: $v',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    ),
  );
}
