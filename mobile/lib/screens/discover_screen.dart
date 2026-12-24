import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'orbit_prototype_screen.dart';

class DiscoverScreen extends StatelessWidget {
  final AppStore store;
  final VoidCallback onOpenSearch;
  final void Function(String participantId) onOpenChat;

  const DiscoverScreen({
    required this.store,
    required this.onOpenSearch,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    final me = store.currentUser;
    final firstName = me.name.split(' ').first;
    final completion = profileCompletion(me);
    final locationBands = store.locationBands;
    final locationOrder = store.locationOrder;
    final users = store.visibleUsers
        .where(
          (u) => isWithinDiscoveryRange(me, u, locationBands: locationBands),
        )
        .toList();
    final topMatches = [...users]
      ..sort((a, b) {
        final byLocation = compareLocationPriority(
          a,
          b,
          me,
          locationBands: locationBands,
          locationOrder: locationOrder,
        );
        if (byLocation != 0) return byLocation;
        return matchingScore(me, b).compareTo(matchingScore(me, a));
      });
    final nearbyMatches =
        users
            .where(
              (u) => hasNearbyLocation(
                u,
                locationBands: locationBands,
                locationOrder: locationOrder,
              ),
            )
            .toList()
          ..sort(
            (a, b) => compareLocationPriority(
              a,
              b,
              me,
              locationBands: locationBands,
              locationOrder: locationOrder,
            ),
          );
    final sameCollege = users
        .where((u) => me.college.isNotEmpty && u.college == me.college)
        .toList();
    final sameLang = users
        .where((u) => u.languages.any(me.languages.contains))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('MitraCircle'),
        actions: [
          IconButton(
            tooltip: 'Open Orbit Lab prototype',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => OrbitPrototypeScreen(
                  store: store,
                  onOpenChat: onOpenChat,
                ),
              ),
            ),
            icon: Icon(Icons.blur_circular_rounded, color: MitraColors.violetDark),
          ),
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Chip(
              avatar: Icon(
                Icons.location_on_outlined,
                size: 14,
                color: MitraColors.violet,
              ),
              label: Text(me.city, style: TextStyle(fontSize: 11.5)),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.refreshFromSupabase(),
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (store.isMockDataPreview)
              Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'LOCAL MOCK PREVIEW · Changes reset when the app reloads',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: MitraColors.muted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: [Color(0xFF6355BD), Color(0xFF8B7BDE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WELCOME TO ${me.city.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: Colors.white70,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Hello, $firstName',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Verified peers who share your college, hometown, or language.',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: MitraColors.violetDark,
                    ),
                    onPressed: onOpenSearch,
                    icon: Icon(Icons.search, size: 17),
                    label: Text('Find your people'),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),
            Material(
              color: Color(0xFF1E193C),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OrbitPrototypeScreen(
                      store: store,
                      onOpenChat: onOpenChat,
                    ),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFF8C7BFF), Color(0xFF4CE6B4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(
                          Icons.blur_circular_rounded,
                          color: Color(0xFF120F26),
                          size: 22,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Try Orbit + Shake Receipt',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Color(0xFF4CE6B4)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'LAB',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: Color(0xFF4CE6B4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Drag bubbles into yours or shake for a match ticket.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFC9C4DF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF4CE6B4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (completion < 70) ...[
              SizedBox(height: 12),
              Card(
                color: MitraColors.violetSoft,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 20,
                        color: MitraColors.violetDark,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your profile is $completion% complete',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: MitraColors.ink,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Finish it to get better matches and more reach.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: MitraColors.violetDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EditProfileScreen(store: store),
                          ),
                        ),
                        child: Text(
                          'Complete',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            SizedBox(height: 22),
            _SectionHeader(
              title: 'People you might click with',
              subtitle: 'Matched by shared background & interests.',
              onSeeAll: onOpenSearch,
            ),
            ...topMatches.take(4).map((p) => _cardWrap(context, p)),
            if (nearbyMatches.isNotEmpty) ...[
              SizedBox(height: 16),
              _SectionHeader(
                title: 'Nearby by distance',
                subtitle: 'Location matches are ordered nearest first. Distances are rounded.',
                onSeeAll: onOpenSearch,
              ),
              ...nearbyMatches.take(3).map((p) => _cardWrap(context, p)),
            ],
            if (sameCollege.isNotEmpty) ...[
              SizedBox(height: 16),
              _SectionHeader(
                title: 'From ${me.college}',
                subtitle: 'Familiar faces from your campus.',
                onSeeAll: onOpenSearch,
              ),
              ...sameCollege.take(3).map((p) => _cardWrap(context, p)),
            ],
            if (sameLang.isNotEmpty) ...[
              SizedBox(height: 16),
              _SectionHeader(
                title: 'A familiar hello',
                subtitle: 'People who speak a language you share.',
                onSeeAll: onOpenSearch,
              ),
              ...sameLang.take(3).map((p) => _cardWrap(context, p)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cardWrap(BuildContext context, Profile p) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: ProfileCard(
        profile: p,
        store: store,
        onOpen: () => showProfileDetailSheet(
          context,
          store: store,
          profile: p,
          onMessage: () {
            store.ensureConversation(p.id);
            onOpenChat(p.id);
          },
        ),
        onConnect: () {
          final pending = store.pendingRequestWith(p.id);
          if (pending != null && pending.toId == store.currentUser.id) {
            store.updateRequestStatus(pending.id, RequestStatus.accepted);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Connected with ${p.name}!')),
            );
          } else {
            showIntroRequestSheet(context, store: store, target: p);
          }
        },
        onMessage: () {
          store.ensureConversation(p.id);
          onOpenChat(p.id);
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: MitraColors.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: MitraColors.muted),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onSeeAll, child: Text('See all')),
        ],
      ),
    );
  }
}
