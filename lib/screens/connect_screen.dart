import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import 'emergency_screen.dart';
import 'forms.dart';

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    final top = MediaQuery.of(context).padding.top;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final contacts = [...store.contacts]
          ..sort((a, b) {
            final la =
                store.lastMessage(a.id!)?.sentAt.millisecondsSinceEpoch ?? 0;
            final lb =
                store.lastMessage(b.id!)?.sentAt.millisecondsSinceEpoch ?? 0;
            return lb.compareTo(la);
          });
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
                        Text('CARE TEAM', style: T.tiny),
                        SizedBox(height: 4),
                        Text('Connect', style: T.h1),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.person_add_alt_rounded,
                    onTap: () => showContactForm(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: 60,
              child: Tilt3D(
                maxAngle: 0.1,
                onTap: () => Navigator.push(
                  context,
                  DepthRoute(const EmergencyScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppGradients.rose,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: softShadow(AppColors.rose, 0.4),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.emergency_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Emergency SOS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${store.contacts.where((c) => c.isEmergency).length} contacts will be alerted',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader('Your circle'),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: store.contacts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (_, i) {
                  final c = store.contacts[i];
                  return FadeSlideIn(
                    delay: 100 + i * 60,
                    offset: const Offset(0.3, 0),
                    child: Pressable(
                      onTap: () => Navigator.push(
                        context,
                        DepthRoute(ChatScreen(contactId: c.id!)),
                      ),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              Avatar(
                                initials: c.initials,
                                colorIndex: c.colorIndex,
                                size: 60,
                              ),
                              if (c.isEmergency)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: AppColors.rose,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.star_rounded,
                                      color: Colors.white,
                                      size: 11,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _shortName(c.name),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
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
            const SectionHeader('Conversations'),
            for (var i = 0; i < contacts.length; i++)
              FadeSlideIn(
                delay: 160 + i * 60,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ConversationTile(
                    contact: contacts[i],
                    last: store.lastMessage(contacts[i].id!),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.lock_rounded, size: 14, color: AppColors.sub),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Messages are stored privately on this device only.',
                    style: T.sub,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Contact contact;
  final Message? last;
  const _ConversationTile({required this.contact, this.last});

  @override
  Widget build(BuildContext context) {
    final roleColor = switch (contact.role) {
      'Doctor' => AppColors.sky,
      'Nurse' => AppColors.teal,
      'Service' => AppColors.rose,
      _ => AppColors.violet,
    };
    return Pressable(
      scale: 0.98,
      onTap: () => Navigator.push(
        context,
        DepthRoute(ChatScreen(contactId: contact.id!)),
      ),
      onLongPress: () async {
        if (await confirmDialog(
          context,
          'Remove ${contact.name}?',
          'The contact and their conversation will be deleted.',
        )) {
          await CareStore.I.deleteContact(contact.id!);
        }
      },
      child: SoftCard(
        padding: const EdgeInsets.all(14),
        radius: 22,
        child: Row(
          children: [
            Avatar(
              initials: contact.initials,
              colorIndex: contact.colorIndex,
              size: 52,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          contact.name,
                          style: T.h3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          contact.role,
                          style: TextStyle(
                            color: roleColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    last == null
                        ? contact.phone
                        : '${last!.fromMe ? 'You: ' : ''}${last!.text}',
                    style: T.sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (last != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(_ago(last!.sentAt), style: T.tiny),
              ),
          ],
        ),
      ),
    );
  }
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  return DateFormat('d MMM').format(t);
}

// ---------------------------------------------------------------- chat
class ChatScreen extends StatefulWidget {
  final int contactId;
  const ChatScreen({super.key, required this.contactId});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _ctrl.clear();
    await CareStore.I.sendMessage(widget.contactId, text.trim());
    await Future.delayed(const Duration(milliseconds: 60));
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _vitalsSummary() {
    final s = CareStore.I;
    final p = s.selected;
    if (p == null) return 'No patient selected.';
    final parts = <String>[];
    for (final m in VitalMeta.all) {
      final v = s.latestVital(p.id!, m.key);
      if (v != null) parts.add('${m.label}: ${v.display} ${m.unit}');
    }
    final doses = s.dosesOn(DateTime.now(), patientId: p.id);
    return '📋 Update for ${p.name} (${DateFormat('d MMM').format(DateTime.now())})\n'
        '${parts.join('\n')}\n'
        '💊 Doses given today: ${doses.where((d) => d.taken).length}/${doses.length}';
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = CareStore.I;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final c = store.contact(widget.contactId);
        if (c == null) return const Scaffold();
        final msgs = store.thread(c.id!);
        return Scaffold(
          body: AuroraBackground(
            child: Column(
              children: [
                // header
                ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        MediaQuery.of(context).padding.top + 8,
                        16,
                        12,
                      ),
                      color: Colors.white.withValues(alpha: 0.75),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          Hero(
                            tag: 'contact-${c.id}',
                            child: Avatar(
                              initials: c.initials,
                              colorIndex: c.colorIndex,
                              size: 44,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: T.h3),
                                Text('${c.role} · ${c.phone}', style: T.sub),
                              ],
                            ),
                          ),
                          CircleIconButton(
                            icon: Icons.call_rounded,
                            color: Colors.white,
                            bg: AppColors.green,
                            onTap: () => toast(
                              context,
                              'Calling ${c.phone}…',
                              icon: Icons.call_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: msgs.isEmpty
                      ? const Center(
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'Start the conversation',
                            subtitle:
                                'Share updates, questions or a vitals summary.',
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          itemCount: msgs.length,
                          itemBuilder: (_, i) => _Bubble(
                            msg: msgs[i],
                            showTime:
                                i == msgs.length - 1 ||
                                msgs[i + 1].fromMe != msgs[i].fromMe,
                          ),
                        ),
                ),
                // quick replies
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _quick('📊 Share vitals', () => _send(_vitalsSummary())),
                      _quick(
                        '✅ Medicines given',
                        () => _send('All medicines given on time ✅'),
                      ),
                      _quick(
                        '🙂 Doing well today',
                        () => _send('Doing well today, resting comfortably 🙂'),
                      ),
                      _quick(
                        '📞 Please call me',
                        () => _send('Please call me when you are free 📞'),
                      ),
                    ],
                  ),
                ),
                // input
                Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    MediaQuery.of(context).padding.bottom + 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: softShadow(AppColors.primary, 0.1),
                          ),
                          child: TextField(
                            controller: _ctrl,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            onSubmitted: _send,
                            decoration: const InputDecoration(
                              hintText: 'Write a message…',
                              fillColor: Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Pressable(
                        onTap: () => _send(_ctrl.text),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            shape: BoxShape.circle,
                            boxShadow: softShadow(AppColors.primary, 0.4),
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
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

  Widget _quick(String label, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  final Message msg;
  final bool showTime;
  const _Bubble({required this.msg, required this.showTime});
  @override
  Widget build(BuildContext context) {
    final me = msg.fromMe;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(
        scale: 0.85 + 0.15 * v,
        alignment: me ? Alignment.bottomRight : Alignment.bottomLeft,
        child: Opacity(opacity: v.clamp(0, 1), child: child),
      ),
      child: Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: me
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: me ? AppGradients.primary : null,
                color: me ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(22),
                  topRight: const Radius.circular(22),
                  bottomLeft: Radius.circular(me ? 22 : 6),
                  bottomRight: Radius.circular(me ? 6 : 22),
                ),
                boxShadow: softShadow(
                  me ? AppColors.primary : AppColors.ink,
                  me ? 0.25 : 0.06,
                ),
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  color: me ? Colors.white : AppColors.ink,
                  fontSize: 15,
                  height: 1.35,
                ),
              ),
            ),
            if (showTime)
              Padding(
                padding: const EdgeInsets.only(
                  top: 4,
                  bottom: 6,
                  left: 4,
                  right: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('h:mm a').format(msg.sentAt),
                      style: T.tiny,
                    ),
                    if (me) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _shortName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length > 1 && parts.first == 'Dr.') return 'Dr. ${parts[1]}';
  if (parts.length > 1 && parts.first == 'Nurse') return parts[1];
  return parts.first;
}
