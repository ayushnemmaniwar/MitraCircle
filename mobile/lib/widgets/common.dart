import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';

class MitraAvatar extends StatelessWidget {
  final Profile profile;
  final double size;

  const MitraAvatar({required this.profile, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MitraColors.violetSoft,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials(profile.name),
        style: TextStyle(
          color: MitraColors.violetDark,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.34,
        ),
      ),
    );

    if (profile.avatar.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        profile.avatar,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  final Profile profile;
  final bool showDetail;

  const VerifiedBadge({required this.profile, this.showDetail = false});

  @override
  Widget build(BuildContext context) {
    if (!profile.verified) return SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: MitraColors.greenSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 13, color: MitraColors.green),
          SizedBox(width: 3),
          Text(
            showDetail && profile.verifiedBy.isNotEmpty
                ? 'Verified · ${profile.verifiedBy}'
                : 'Verified',
            style: TextStyle(
              color: MitraColors.green,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileCard extends StatelessWidget {
  final Profile profile;
  final AppStore store;
  final VoidCallback onOpen;
  final VoidCallback onConnect;
  final VoidCallback onMessage;
  final bool showLocationBandOnly;

  const ProfileCard({
    required this.profile,
    required this.store,
    required this.onOpen,
    required this.onConnect,
    required this.onMessage,
    this.showLocationBandOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final connected = store.isConnectedTo(profile.id);
    final pending = store.pendingRequestWith(profile.id);
    final outgoing = pending?.fromId == store.currentUser.id;
    final shared = sharedDetails(store.currentUser, profile);
    final band = _profileLocationLabel(
      store,
      profile,
      showLocationBandOnly: showLocationBandOnly,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MitraAvatar(profile: profile, size: 52),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              profile.age != null
                                  ? '${profile.name}, ${profile.age}'
                                  : profile.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: MitraColors.ink,
                              ),
                            ),
                            VerifiedBadge(profile: profile),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 13, color: MitraColors.subtle),
                            SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                '${profile.locality}, ${profile.city}'
                                '${band.isNotEmpty && band != 'Same city' ? ' · $band' : ''}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: MitraColors.muted,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3),
                        Text(
                          displayWorkLabel(profile, connected: connected),
                          style: TextStyle(
                            fontSize: 12,
                            color: MitraColors.ink.withValues(alpha: 0.78),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (shared.isNotEmpty) ...[
                SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: MitraColors.violetSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    shared.take(2).join(' · '),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: MitraColors.violetDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: profile.languages
                    .take(3)
                    .map(
                      (lang) => Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFFF3F2F6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          lang,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: MitraColors.muted,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: connected
                        ? OutlinedButton.icon(
                            onPressed: onMessage,
                            icon: Icon(Icons.chat_bubble_outline, size: 15),
                            label: Text('Message'),
                          )
                        : FilledButton.icon(
                            onPressed: outgoing ? null : onConnect,
                            icon: Icon(
                              outgoing
                                  ? Icons.schedule
                                  : pending != null
                                      ? Icons.check
                                      : Icons.person_add_alt_1_outlined,
                              size: 16,
                            ),
                            label: Text(
                              outgoing
                                  ? 'Requested'
                                  : pending != null
                                      ? 'Accept'
                                      : 'Connect',
                            ),
                          ),
                  ),
                  SizedBox(width: 8),
                  TextButton(
                    onPressed: onOpen,
                    child: Text('View profile'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _profileLocationLabel(
  AppStore store,
  Profile profile, {
  required bool showLocationBandOnly,
}) {
  if (showLocationBandOnly) {
    final locationBand = store.locationMatchingEnabled
        ? store.locationBands[profile.id] ?? ''
        : '';
    if (locationBand.isNotEmpty) return locationBand;
    return hasSamePostalArea(store.currentUser, profile)
        ? 'Same postal area'
        : '';
  }
  return areaProximityLabel(
    store.currentUser,
    profile,
    locationBands: store.locationBands,
  );
}

Future<void> showIntroRequestSheet(
  BuildContext context, {
  required AppStore store,
  required Profile target,
}) async {
  final firstName = target.name.split(' ').first;

  final starters = [
    store.currentUser.college.isNotEmpty &&
            store.currentUser.college == target.college
        ? 'Hey $firstName! Saw we both studied at ${target.college} — would love to connect.'
        : 'Hey $firstName! Building a small circle around ${store.currentUser.locality}.',
    store.currentUser.hometown.isNotEmpty &&
            store.currentUser.hometown == target.hometown
        ? 'Hi $firstName! Nice to meet someone else from ${target.hometown}.'
        : 'Hi $firstName! Any weekend spots or tips around ${target.locality}?',
    'Hey $firstName! Would love to chat and maybe grab chai sometime.',
  ];

  final controller = TextEditingController();
  String? error;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MitraAvatar(profile: target, size: 42),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Say hello to $firstName',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: MitraColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              'A short intro reduces spam and gets more replies.',
              style: TextStyle(fontSize: 12, color: MitraColors.muted),
            ),
            SizedBox(height: 10),
            ...starters.map(
              (s) => Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setSheetState(() {
                    controller.text = s;
                    error = null;
                  }),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: MitraColors.violetSoft,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Color(0xFFE3DDFC)),
                    ),
                    child: Text(
                      s,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MitraColors.violetDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 6),
            TextField(
              controller: controller,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: 'Write a short intro to $firstName...',
                errorText: error,
              ),
              onChanged: (_) {
                if (error != null) setSheetState(() => error = null);
              },
            ),
            SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: Icon(Icons.send_rounded, size: 16),
                label: Text('Send request'),
                onPressed: () async {
                  final err = await store.sendRequest(target, controller.text);
                  if (err != null) {
                    setSheetState(() => error = err);
                    return;
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Intro request sent to $firstName'),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
  controller.dispose();
}

Future<void> showProfileDetailSheet(
  BuildContext context, {
  required AppStore store,
  required Profile profile,
  required VoidCallback onMessage,
  bool showLocationBandOnly = false,
}) async {
  final connected = store.isConnectedTo(profile.id);
  final pending = store.pendingRequestWith(profile.id);
  final shared = sharedDetails(store.currentUser, profile);
  final band = _profileLocationLabel(
    store,
    profile,
    showLocationBandOnly: showLocationBandOnly,
  );
  final firstName = profile.name.split(' ').first;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (ctx, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Row(
            children: [
              MitraAvatar(profile: profile, size: 64),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.age != null
                          ? '${profile.name}, ${profile.age}'
                          : profile.name,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: MitraColors.ink,
                      ),
                    ),
                    SizedBox(height: 4),
                    VerifiedBadge(profile: profile, showDetail: true),
                    SizedBox(height: 4),
                    Text(
                      '${profile.locality}, ${profile.city}'
                      '${band.isNotEmpty && band != 'Same city' ? ' · $band' : ''}',
                      style: TextStyle(fontSize: 12, color: MitraColors.muted),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'report') {
                    await store.reportUser(profile.id);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('Report recorded. Thank you.')),
                      );
                    }
                  } else if (value == 'block') {
                    await store.blockUser(profile.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$firstName has been blocked.')),
                      );
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'report', child: Text('Report profile')),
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
          if (profile.bio.isNotEmpty) ...[
            SizedBox(height: 14),
            Text(
              profile.bio,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: MitraColors.ink.withValues(alpha: 0.85),
              ),
            ),
          ],
          SizedBox(height: 16),
          _InfoTile(
            icon: Icons.school_outlined,
            label: 'COLLEGE',
            value: profile.college.isNotEmpty ? profile.college : 'Not shared',
            sub: profile.graduationYear.isNotEmpty
                ? 'Class of ${profile.graduationYear}'
                : profile.school,
          ),
          _InfoTile(
            icon: Icons.work_outline,
            label: 'WORK',
            value: displayWorkLabel(profile, connected: connected),
            sub: profile.hometown.isNotEmpty ? 'From ${profile.hometown}' : '',
          ),
          if (profile.languages.isNotEmpty) ...[
            SizedBox(height: 10),
            Text('LANGUAGES',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: MitraColors.subtle)),
            SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.languages
                  .map((l) => Chip(label: Text(l)))
                  .toList(),
            ),
          ],
          if (profile.interests.isNotEmpty) ...[
            SizedBox(height: 10),
            Text('INTERESTS',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: MitraColors.subtle)),
            SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.interests
                  .map((i) => Chip(
                        backgroundColor: MitraColors.violetSoft,
                        label: Text(i,
                            style: TextStyle(color: MitraColors.violetDark)),
                      ))
                  .toList(),
            ),
          ],
          if (shared.isNotEmpty) ...[
            SizedBox(height: 14),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MitraColors.violetSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('WHAT YOU HAVE IN COMMON',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: MitraColors.violetDark)),
                  SizedBox(height: 8),
                  ...shared.map(
                    (item) => Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle,
                              size: 14, color: MitraColors.violet),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(item, style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 18),
          if (connected)
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                onMessage();
              },
              icon: Icon(Icons.chat_bubble_outline, size: 17),
              label: Text('Message $firstName'),
            )
          else if (pending != null && pending.fromId == store.currentUser.id)
            OutlinedButton.icon(
              onPressed: null,
              icon: Icon(Icons.schedule, size: 17),
              label: Text('Request sent'),
            )
          else if (pending != null)
            FilledButton.icon(
              onPressed: () async {
                await store.updateRequestStatus(
                    pending.id, RequestStatus.accepted);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: Icon(Icons.check, size: 17),
              label: Text('Accept request'),
            )
          else
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                showIntroRequestSheet(context, store: store, target: profile);
              },
              icon: Icon(Icons.person_add_alt_1_outlined, size: 17),
              label: Text('Send intro request'),
            ),
          SizedBox(height: 8),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined, size: 13, color: MitraColors.green),
                SizedBox(width: 4),
                Text(
                  'Exact street locations are never shared',
                  style: TextStyle(fontSize: 11, color: MitraColors.subtle),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.sub = '',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: MitraColors.violetSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: MitraColors.violetDark),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: MitraColors.subtle)),
                Text(value,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MitraColors.ink)),
                if (sub.isNotEmpty)
                  Text(sub,
                      style: TextStyle(fontSize: 11.5, color: MitraColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MitraColors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: MitraColors.violetSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: MitraColors.violet),
          ),
          SizedBox(height: 12),
          Text(title,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MitraColors.ink)),
          SizedBox(height: 5),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: MitraColors.muted),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 14),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
