import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/painters.dart';

class HealthTip {
  final String category;
  final String title;
  final String summary;
  final String detail;
  final IconData icon;
  final LinearGradient gradient;
  const HealthTip(
    this.category,
    this.title,
    this.summary,
    this.detail,
    this.icon,
    this.gradient,
  );
}

const healthTips = [
  HealthTip(
    'Diabetes',
    'Check sugar at the same times',
    'Consistent timing makes glucose trends meaningful.',
    'Test before breakfast and 2 hours after the main meal. Note food, activity and medicine in the reading note so the doctor can spot patterns.',
    Icons.water_drop_rounded,
    AppGradients.sunset,
  ),
  HealthTip(
    'Heart',
    'Watch for swelling',
    'Sudden weight gain can signal fluid build-up.',
    'For heart-failure patients, weigh every morning. A gain of more than 2 kg in 3 days, or swollen ankles, should be reported to the doctor.',
    Icons.favorite_rounded,
    AppGradients.rose,
  ),
  HealthTip(
    'Safety',
    'Prevent falls at home',
    'Clear paths, good lighting and grab bars save lives.',
    'Remove loose rugs, add night lights between bedroom and bathroom, use non-slip mats, and keep frequently used items within easy reach.',
    Icons.shield_rounded,
    AppGradients.ocean,
  ),
  HealthTip(
    'Medication',
    'Use a weekly pill organiser',
    'Fill it once a week to avoid missed or double doses.',
    'Keep the organiser away from heat and humidity. Mark each dose as given in CareNest so family members can see progress.',
    Icons.medication_rounded,
    AppGradients.violet,
  ),
  HealthTip(
    'Nutrition',
    'Hydration matters',
    'Older adults often don\'t feel thirsty.',
    'Offer water, buttermilk or soups regularly through the day unless the doctor has restricted fluids. Dark urine is a sign of dehydration.',
    Icons.local_drink_rounded,
    AppGradients.teal,
  ),
  HealthTip(
    'Blood pressure',
    'Measure BP correctly',
    'Rest 5 minutes, sit upright, arm at heart level.',
    'Avoid caffeine 30 minutes before. Take two readings one minute apart and record the average for best accuracy.',
    Icons.bloodtype_rounded,
    AppGradients.rose,
  ),
  HealthTip(
    'Caregiver',
    'Care for yourself too',
    'Rest and support help you give better care.',
    'Share duties with family, take short breaks, sleep well and talk to someone when feeling overwhelmed. Caregiver burnout is real and common.',
    Icons.self_improvement_rounded,
    AppGradients.mint,
  ),
  HealthTip(
    'Mobility',
    'Gentle daily movement',
    'Short walks and stretches keep joints flexible.',
    'Even 10 minutes of assisted walking or chair exercises improves circulation, mood and sleep. Always stay close for support.',
    Icons.directions_walk_rounded,
    AppGradients.primary,
  ),
];

class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});
  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  String _cat = 'All';

  @override
  Widget build(BuildContext context) {
    final cats = [
      'All',
      ...{for (final t in healthTips) t.category},
    ];
    final list = _cat == 'All'
        ? healthTips
        : healthTips.where((t) => t.category == _cat).toList();
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      body: AuroraBackground(
        colors: const [
          AppColors.amber,
          AppColors.teal,
          AppColors.rose,
          AppColors.violet,
        ],
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, top + 8, 0, 40),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(child: Text('Health tips', style: T.h2)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FadeSlideIn(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppGradients.night,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: softShadow(AppColors.primaryDeep, 0.4),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Learn & care better',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tap any card to flip it and read practical guidance.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Heart3D(size: 76),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: cats.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Pressable(
                  onTap: () => setState(() => _cat = cats[i]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cats[i] == _cat ? AppColors.ink : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cats[i],
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: cats[i] == _cat ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < list.length; i++)
              Padding(
                key: ValueKey(list[i].title),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: FadeSlideIn(
                  delay: i * 70,
                  child: TipFlipCard(tip: list[i]),
                ),
              ),
          ],
        ),
      ).withStatusBarScrim(context),
    );
  }
}

class TipFlipCard extends StatelessWidget {
  final HealthTip tip;
  const TipFlipCard({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    return FlipCard(
      front: Container(
        height: 150,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: softShadow(tip.gradient.colors.last, 0.14),
        ),
        child: Row(
          children: [
            IconTile(icon: tip.icon, gradient: tip.gradient, size: 58),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tip.category.toUpperCase(),
                    style: T.tiny.copyWith(color: tip.gradient.colors.last),
                  ),
                  const SizedBox(height: 4),
                  Text(tip.title, style: T.h3),
                  const SizedBox(height: 4),
                  Text(
                    tip.summary,
                    style: T.sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.flip_rounded,
              color: AppColors.sub.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
      back: Container(
        height: 150,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: tip.gradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: softShadow(tip.gradient.colors.last, 0.4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(tip.icon, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tip.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                tip.detail,
                overflow: TextOverflow.fade,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
