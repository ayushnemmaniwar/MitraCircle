import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class BlockedUsersScreen extends StatefulWidget {
  final AppStore store;

  const BlockedUsersScreen({required this.store});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    widget.store.refreshBlockedUsers();
  }

  Future<void> _confirmUnblock(BlockedUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Unblock ${user.name}?'),
        content: Text(
          'They will be able to see your profile again and send a new connection request. Previous chats are not automatically reopened.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Unblock'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busyIds.add(user.id));
    final err = await widget.store.unblockUser(user.id);
    if (!mounted) return;
    setState(() => _busyIds.remove(user.id));

    messenger.showSnackBar(
      SnackBar(
        content: Text(err ?? '${user.name} has been unblocked.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final blocked = widget.store.blockedUsers;

        return Scaffold(
          appBar: AppBar(title: Text('Blocked people')),
          body: blocked.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.verified_user_outlined,
                    title: 'No blocked people',
                    description:
                        'People you block are hidden from discovery, requests, and chat. You can unblock them here anytime.',
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.all(16),
                  itemCount: blocked.length,
                  separatorBuilder: (_, __) => SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final u = blocked[i];
                    final busy = _busyIds.contains(u.id);
                    final dummyProfile = Profile(
                      id: u.id,
                      name: u.name,
                      email: '',
                      city: '',
                      avatar: u.avatar,
                      joinedAt: u.blockedAt,
                    );

                    return Card(
                      child: ListTile(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: MitraAvatar(profile: dummyProfile, size: 44),
                        title: Text(
                          u.name,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Blocked ${shortTime(u.blockedAt)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: MitraColors.muted,
                          ),
                        ),
                        trailing: OutlinedButton(
                          onPressed: busy ? null : () => _confirmUnblock(u),
                          child: Text(busy ? 'Working...' : 'Unblock'),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
