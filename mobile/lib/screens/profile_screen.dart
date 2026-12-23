import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'onboarding_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppStore store;

  const ProfileScreen({required this.store});

  @override
  Widget build(BuildContext context) {
    final p = store.currentUser;
    final completion = profileCompletion(p);

    return Scaffold(
      appBar: AppBar(title: Text('My profile')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  MitraAvatar(profile: p, size: 64),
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
                          '${p.locality}, ${p.city} · From ${p.hometown}',
                          style:
                              TextStyle(fontSize: 12, color: MitraColors.muted),
                        ),
                      ],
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Profile completeness',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('$completion%',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: MitraColors.violetDark)),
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
                      Icon(Icons.shield_outlined,
                          size: 18, color: MitraColors.green),
                      SizedBox(width: 7),
                      Text('Your privacy, your way',
                          style: TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Profile visible in discovery',
                        style: TextStyle(fontSize: 13)),
                    value: p.visible,
                    onChanged: (v) =>
                        store.saveProfile(p.copyWith(visible: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Hide company until connected',
                        style: TextStyle(fontSize: 13)),
                    value: p.hideCompanyUntilConnected,
                    onChanged: (v) => store.saveProfile(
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
                        .map((w) =>
                            DropdownMenuItem(value: w, child: Text(w.label)))
                        .toList(),
                    onChanged: (w) {
                      if (w != null) store.saveProfile(p.copyWith(whoCanSee: w));
                    },
                  ),
                  SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: p.discoveryRange,
                    decoration: InputDecoration(
                      labelText: 'Discovery range (no exact km shown)',
                    ),
                    items: ['Same area', 'Nearby', 'Whole city']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (r) {
                      if (r != null) {
                        store.saveProfile(p.copyWith(discoveryRange: r));
                      }
                    },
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
                  Text('Demo controls',
                      style: TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w800)),
                  SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(store: store),
                      ),
                    ),
                    icon: Icon(Icons.person_add_outlined, size: 17),
                    label: Text('Try 2-step sign-up flow'),
                  ),
                  SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      store.resetDemo();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Demo data reset')),
                      );
                    },
                    icon: Icon(Icons.refresh, size: 17),
                    label: Text('Reset demo data'),
                  ),
                  SizedBox(height: 8),
                  Text(
                    store.supabaseEnabled
                        ? 'Connected to Supabase backend.'
                        : 'Running in local demo mode (zero cost). Pass SUPABASE_URL & SUPABASE_ANON_KEY to enable live backend.',
                    style: TextStyle(fontSize: 11, color: MitraColors.muted),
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
