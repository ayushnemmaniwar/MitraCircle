import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class MessagesScreen extends StatefulWidget {
  final AppStore store;
  final String? initialParticipantId;
  final VoidCallback onClearedInitial;

  const MessagesScreen({
    required this.store,
    this.initialParticipantId,
    required this.onClearedInitial,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  @override
  void didUpdateWidget(covariant MessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pid = widget.initialParticipantId;
    if (pid != null && pid != oldWidget.initialParticipantId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onClearedInitial();
        final target = widget.store.findUser(pid);
        if (target != null && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                store: widget.store,
                participant: target,
              ),
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final convos = widget.store.activeConversations;

    return Scaffold(
      appBar: AppBar(title: Text('Messages')),
      body: convos.isEmpty
          ? Padding(
              padding: EdgeInsets.all(16),
              child: EmptyStateCard(
                icon: Icons.chat_bubble_outline,
                title: 'No conversations yet',
                description:
                    'Accept a connection request to start chatting 1-on-1.',
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.all(16),
              itemCount: convos.length,
              separatorBuilder: (_, __) => SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final c = convos[i];
                final profile = widget.store.findUser(c.participantId);
                if (profile == null) return SizedBox.shrink();
                final latest = c.messages.isNotEmpty ? c.messages.last : null;

                return Card(
                  child: ListTile(
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: MitraAvatar(profile: profile, size: 46),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.name,
                            style: TextStyle(fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 6),
                        VerifiedBadge(profile: profile),
                      ],
                    ),
                    subtitle: Text(
                      latest?.text ?? 'You are connected — say hello!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: MitraColors.muted),
                    ),
                    trailing: latest != null
                        ? Text(
                            shortTime(latest.sentAt),
                            style: TextStyle(
                                fontSize: 10.5, color: MitraColors.subtle),
                          )
                        : null,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatDetailScreen(
                          store: widget.store,
                          participant: profile,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class ChatDetailScreen extends StatefulWidget {
  final AppStore store;
  final Profile participant;

  const ChatDetailScreen({required this.store, required this.participant});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    widget.store.sendMessage(widget.participant.id, text);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = widget.participant;
        final firstName = p.name.split(' ').first;
        final convo = widget.store.activeConversations.firstWhere(
          (c) => c.participantId == p.id,
          orElse: () => Conversation(
            id: 'empty',
            participantId: p.id,
            messages: [],
          ),
        );

        final starters = [
          'Hey $firstName! Grab chai around ${p.locality.isNotEmpty ? p.locality : p.city} this weekend?',
          widget.store.currentUser.college.isNotEmpty &&
                  widget.store.currentUser.college == p.college
              ? 'Which batch were you at ${p.college}?'
              : 'Any favourite weekend spots in ${p.city}?',
          'What do you usually do on weekends here?',
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                MitraAvatar(profile: p, size: 34),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: TextStyle(fontSize: 15)),
                      Text(
                        'Connected · ${p.locality}, ${p.city}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: MitraColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'profile') {
                    showProfileDetailSheet(
                      context,
                      store: widget.store,
                      profile: p,
                      onMessage: () {},
                    );
                  } else if (v == 'disconnect') {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        title: Text('Disconnect from $firstName?'),
                        content: Text(
                          'Chat will close and messaging will stop until you reconnect. This does not block them.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dCtx).pop(false),
                            child: Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(dCtx).pop(true),
                            child: Text('Disconnect'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                    final nav = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final err = await widget.store.disconnectUser(p.id);
                    if (err != null) {
                      messenger.showSnackBar(SnackBar(content: Text(err)));
                      return;
                    }
                    nav.pop();
                    messenger.showSnackBar(
                      SnackBar(content: Text('Disconnected from $firstName.')),
                    );
                  } else if (v == 'report') {
                    final messenger = ScaffoldMessenger.of(context);
                    await widget.store.reportUser(p.id);
                    messenger.showSnackBar(
                      SnackBar(content: Text('Report recorded. Thank you.')),
                    );
                  } else if (v == 'block') {
                    final nav = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    await widget.store.blockUser(p.id);
                    nav.pop();
                    messenger.showSnackBar(
                      SnackBar(content: Text('$firstName has been blocked.')),
                    );
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'profile', child: Text('View profile')),
                  PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
                  PopupMenuItem(value: 'report', child: Text('Report person')),
                  PopupMenuItem(
                    value: 'block',
                    child: Text(
                      'Block this person',
                      style: TextStyle(color: MitraColors.danger),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(16),
                  children: [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'You and $firstName are connected',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: MitraColors.muted,
                          ),
                        ),
                      ),
                    ),
                    ...convo.messages.map((m) {
                      final mine = m.senderId == widget.store.currentUser.id;
                      return Align(
                        alignment:
                            mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: 280),
                          margin: EdgeInsets.only(bottom: 8),
                          padding:
                              EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                          decoration: BoxDecoration(
                            color: mine ? MitraColors.violet : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: mine
                                ? null
                                : Border.all(color: MitraColors.line),
                          ),
                          child: Column(
                            crossAxisAlignment: mine
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.text,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: mine ? Colors.white : MitraColors.ink,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                shortTime(m.sentAt),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: mine
                                      ? Colors.white70
                                      : MitraColors.subtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Container(
                color: Colors.white,
                padding: EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: starters
                              .map(
                                (s) => Padding(
                                  padding: EdgeInsets.only(right: 6, bottom: 8),
                                  child: ActionChip(
                                    backgroundColor: MitraColors.violetSoft,
                                    side: BorderSide(color: Color(0xFFE3DDFC)),
                                    label: Text(
                                      s,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: MitraColors.violetDark,
                                      ),
                                    ),
                                    onPressed: () {
                                      _ctrl.text = s;
                                      _ctrl.selection =
                                          TextSelection.fromPosition(
                                        TextPosition(offset: s.length),
                                      );
                                    },
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _send,
                              decoration: InputDecoration(
                                hintText: 'Message $firstName...',
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: MitraColors.violet,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _send(_ctrl.text),
                            icon: Icon(Icons.send_rounded, size: 19),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
