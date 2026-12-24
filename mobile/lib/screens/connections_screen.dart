import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class ConnectionsScreen extends StatelessWidget {
  final AppStore store;
  final void Function(String participantId) onOpenChat;
  final VoidCallback onDiscover;

  const ConnectionsScreen({
    required this.store,
    required this.onOpenChat,
    required this.onDiscover,
  });

  @override
  Widget build(BuildContext context) {
    final meId = store.currentUser.id;
    final accepted = store.requests
        .where((r) =>
            r.status == RequestStatus.accepted &&
            (r.fromId == meId || r.toId == meId) &&
            !store.blockedIds.contains(r.fromId == meId ? r.toId : r.fromId))
        .toList();
    final received = store.requests
        .where((r) =>
            r.status == RequestStatus.pending &&
            r.toId == meId &&
            !store.blockedIds.contains(r.fromId))
        .toList();
    final sent = store.requests
        .where((r) => r.status == RequestStatus.pending && r.fromId == meId)
        .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Connections'),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(62),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${store.requestsLeftToday} of $dailyRequestLimit intro requests left today',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MitraColors.violetDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                TabBar(
                  labelColor: MitraColors.violetDark,
                  indicatorColor: MitraColors.violet,
                  tabs: [
                    Tab(text: 'Connected (${accepted.length})'),
                    Tab(text: 'Received (${received.length})'),
                    Tab(text: 'Sent (${sent.length})'),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(context, accepted, 'connected'),
            _buildList(context, received, 'received'),
            _buildList(context, sent, 'sent'),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ConnectionRequest> items,
    String mode,
  ) {
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => store.refreshFromSupabase(),
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(16),
          children: [
            EmptyStateCard(
              icon: mode == 'received'
                  ? Icons.favorite_border
                  : mode == 'sent'
                      ? Icons.send_outlined
                      : Icons.group_outlined,
              title: mode == 'received'
                  ? 'No pending requests'
                  : mode == 'sent'
                      ? 'No sent requests'
                      : 'Your circle is just starting',
              description: mode == 'received'
                  ? 'Incoming intro requests will appear here with the sender’s note.'
                  : 'Find verified peers who share your background.',
              actionLabel: 'Discover people',
              onAction: onDiscover,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => store.refreshFromSupabase(),
      child: ListView.separated(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => SizedBox(height: 10),
        itemBuilder: (ctx, i) {
        final req = items[i];
        final otherId =
            req.fromId == store.currentUser.id ? req.toId : req.fromId;
        final profile = store.findUser(otherId);
        if (profile == null) return SizedBox.shrink();

        return Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MitraAvatar(profile: profile, size: 46),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(profile.name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14)),
                              VerifiedBadge(profile: profile),
                            ],
                          ),
                          Text(
                            '${profile.locality}, ${profile.city}'
                            '${profile.college.isNotEmpty ? ' · ${profile.college}' : ''}',
                            style: TextStyle(
                                fontSize: 11.5, color: MitraColors.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(shortTime(req.createdAt),
                        style: TextStyle(
                            fontSize: 10.5, color: MitraColors.subtle)),
                  ],
                ),
                if (mode != 'connected' && req.note.isNotEmpty) ...[
                  SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MitraColors.violetSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '“${req.note}”',
                      style: TextStyle(
                        fontSize: 12,
                        color: MitraColors.violetDark,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 10),
                Row(
                  children: [
                    if (mode == 'connected') ...[
                      FilledButton.icon(
                        onPressed: () {
                          store.ensureConversation(profile.id);
                          onOpenChat(profile.id);
                        },
                        icon: Icon(Icons.chat_bubble_outline, size: 15),
                        label: Text('Message'),
                      ),
                      Spacer(),
                      PopupMenuButton<String>(
                        tooltip: 'Connection options',
                        onSelected: (v) async {
                          if (v == 'disconnect') {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                title: Text('Disconnect from ${profile.name}?'),
                                content: Text(
                                  'Chat will close and messaging will stop until you reconnect. This does not block them.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dCtx).pop(false),
                                    child: Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dCtx).pop(true),
                                    child: Text('Disconnect'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            if (!context.mounted) return;
                            final messenger = ScaffoldMessenger.of(context);
                            final err =
                                await store.disconnectUser(profile.id);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  err ??
                                      'Disconnected from ${profile.name}.',
                                ),
                              ),
                            );
                          } else if (v == 'block') {
                            final messenger = ScaffoldMessenger.of(context);
                            await store.blockUser(profile.id);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${profile.name} has been blocked.',
                                ),
                              ),
                            );
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'disconnect',
                            child: Text('Disconnect'),
                          ),
                          PopupMenuItem(
                            value: 'block',
                            child: Text(
                              'Block',
                              style: TextStyle(color: MitraColors.danger),
                            ),
                          ),
                        ],
                      ),
                    ]
                    else if (mode == 'received') ...[
                      FilledButton.icon(
                        onPressed: () => store.updateRequestStatus(
                            req.id, RequestStatus.accepted),
                        icon: Icon(Icons.check, size: 15),
                        label: Text('Accept'),
                      ),
                      SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => store.updateRequestStatus(
                            req.id, RequestStatus.rejected),
                        child: Text('Decline'),
                      ),
                      Spacer(),
                      TextButton(
                        onPressed: () => store.blockUser(profile.id),
                        child: Text(
                          'Block',
                          style: TextStyle(color: MitraColors.danger),
                        ),
                      ),
                    ] else ...[
                      Chip(label: Text('Pending')),
                      Spacer(),
                      TextButton(
                        onPressed: () => store.updateRequestStatus(
                            req.id, RequestStatus.cancelled),
                        child: Text('Cancel'),
                      ),
                    ],
                  ],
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
