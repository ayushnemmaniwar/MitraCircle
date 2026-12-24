import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/common.dart';
import 'blocked_users_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppStore store;

  const ProfileScreen({required this.store});

  Future<void> _updatePrivacy(BuildContext context, Profile updated) async {
    final messenger = ScaffoldMessenger.of(context);
    final err = await store.saveProfile(updated);
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _changePhoto(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showAvatarPickerSheet(
      context,
      hasExistingPhoto: store.currentUser.avatar.isNotEmpty,
    );
    if (picked == null) return;

    String? err;
    if (picked.action == AvatarAction.remove) {
      err = await store.removeAvatar();
      messenger.showSnackBar(
        SnackBar(content: Text(err ?? 'Profile photo removed.')),
      );
    } else if (picked.image != null) {
      err = await store.updateAvatar(
        picked.image!.bytes,
        ext: picked.image!.ext,
        contentType: picked.image!.contentType,
      );
      messenger.showSnackBar(
        SnackBar(content: Text(err ?? 'Profile photo updated!')),
      );
    }
  }

  Future<void> _setLocationMatching(BuildContext context, bool enabled) async {
    try {
      await store.setLocationMatchingEnabled(enabled);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  Future<void> _refreshLocation(BuildContext context) async {
    try {
      await store.refreshMyLocation();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nearby matching location updated')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = store.currentUser;
    final completion = profileCompletion(p);

    return Scaffold(
      appBar: AppBar(
        title: Text('My profile'),
        actions: [
          if (store.isSyncing)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Edit profile',
              icon: Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(store: store),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => _changePhoto(context),
                        child: Stack(
                          children: [
                            MitraAvatar(profile: p, size: 64),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: MitraColors.violet,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  size: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.age != null ? '${p.name}, ${p.age}' : p.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: MitraColors.ink,
                              ),
                            ),
                            SizedBox(height: 4),
                            VerifiedBadge(profile: p, showDetail: true),
                            SizedBox(height: 4),
                            Text(
                              [
                                    if (p.locality.isNotEmpty) p.locality,
                                    p.city,
                                  ].join(', ') +
                                  (p.hometown.isNotEmpty
                                      ? ' · From ${p.hometown}'
                                      : ''),
                              style: TextStyle(
                                fontSize: 12,
                                color: MitraColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(store: store),
                      ),
                    ),
                    icon: Icon(Icons.edit_outlined, size: 17),
                    label: Text('Edit profile'),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Profile completeness',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$completion%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: MitraColors.violetDark,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: completion / 100,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(999),
                    backgroundColor: MitraColors.line,
                    color: MitraColors.violet,
                  ),
                  if (completion < 100) ...[
                    SizedBox(height: 8),
                    Text(
                      'A more complete profile helps you show up in more matches and earn trust faster.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MitraColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: MitraColors.green,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Your privacy, your way',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Profile visible in discovery',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: p.visible,
                    onChanged: (v) =>
                        _updatePrivacy(context, p.copyWith(visible: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Hide company until connected',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: p.hideCompanyUntilConnected,
                    onChanged: (v) => _updatePrivacy(
                      context,
                      p.copyWith(hideCompanyUntilConnected: v),
                    ),
                  ),
                  SizedBox(height: 6),
                  DropdownButtonFormField<WhoCanSee>(
                    initialValue: p.whoCanSee,
                    decoration: InputDecoration(
                      labelText: 'Who can see my profile?',
                    ),
                    items: WhoCanSee.values
                        .map(
                          (w) =>
                              DropdownMenuItem(value: w, child: Text(w.label)),
                        )
                        .toList(),
                    onChanged: (w) {
                      if (w != null) {
                        _updatePrivacy(context, p.copyWith(whoCanSee: w));
                      }
                    },
                  ),
                  SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: p.discoveryRange,
                    decoration: InputDecoration(
                      labelText: 'Discovery range (no exact km shown)',
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'Same area',
                        child: Text('Same area (up to 4 km)'),
                      ),
                      DropdownMenuItem(
                        value: 'Nearby',
                        child: Text('Nearby (up to 10 km)'),
                      ),
                      DropdownMenuItem(
                        value: 'Whole city',
                        child: Text('Whole city'),
                      ),
                    ],
                    onChanged: (r) {
                      if (r != null) {
                        _updatePrivacy(context, p.copyWith(discoveryRange: r));
                      }
                    },
                  ),
                  SizedBox(height: 10),
                  if (store.supabaseEnabled) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Use my location for nearby matches',
                        style: TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        'Your coordinates are stored privately for matching and '
                        'deleted when you turn this off. Others see only area '
                        'labels. No background tracking.',
                        style: TextStyle(fontSize: 11.5),
                      ),
                      value: store.locationMatchingEnabled,
                      onChanged: store.locationMatchingBusy
                          ? null
                          : (enabled) => _setLocationMatching(context, enabled),
                    ),
                    if (store.locationMatchingBusy)
                      LinearProgressIndicator(
                        minHeight: 3,
                        color: MitraColors.violet,
                      ),
                    if (store.locationMatchingError != null)
                      Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          store.locationMatchingError!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: MitraColors.muted,
                          ),
                        ),
                      ),
                    if (store.locationMatchingEnabled)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: store.locationMatchingBusy
                              ? null
                              : () => _refreshLocation(context),
                          icon: Icon(Icons.my_location, size: 16),
                          label: Text('Update my location'),
                        ),
                      ),
                    if (store.postalAreaError != null)
                      Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          store.postalAreaError!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: MitraColors.muted,
                          ),
                        ),
                      ),
                  ] else
                    Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Secure location matching is available when connected '
                        'to Supabase.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: MitraColors.muted,
                        ),
                      ),
                    ),
                  SizedBox(height: 8),
                  Divider(color: MitraColors.line),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.block_outlined,
                      size: 19,
                      color: MitraColors.muted,
                    ),
                    title: Text(
                      store.blockedIds.isEmpty
                          ? 'Blocked people'
                          : 'Blocked people (${store.blockedIds.length})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Review or unblock people you have blocked',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MitraColors.muted,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: MitraColors.subtle,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BlockedUsersScreen(store: store),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Account',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    p.email.isEmpty ? 'Signed in' : p.email,
                    style: TextStyle(fontSize: 12.5, color: MitraColors.muted),
                  ),
                  SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await store.signOut();
                      messenger.showSnackBar(
                        SnackBar(content: Text('Logged out')),
                      );
                    },
                    icon: Icon(Icons.logout, size: 17),
                    label: Text('Log out'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
