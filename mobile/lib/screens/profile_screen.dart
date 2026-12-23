import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'onboarding_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppStore store;

  const ProfileScreen({required this.store});

  Future<void> _updatePrivacy(BuildContext context, Profile updated) async {
    final messenger = ScaffoldMessenger.of(context);
    final err = await store.saveProfile(updated);
    if (err != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(err)),
      );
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
                              [
                                if (p.locality.isNotEmpty) p.locality,
                                p.city,
                              ].join(', ') +
                                  (p.hometown.isNotEmpty
                                      ? ' · From ${p.hometown}'
                                      : ''),
                              style: TextStyle(
                                  fontSize: 12, color: MitraColors.muted),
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
                        _updatePrivacy(context, p.copyWith(visible: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Hide company until connected',
                        style: TextStyle(fontSize: 13)),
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
                        .map((w) =>
                            DropdownMenuItem(value: w, child: Text(w.label)))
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
                    items: ['Same area', 'Nearby', 'Whole city']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (r) {
                      if (r != null) {
                        _updatePrivacy(
                          context,
                          p.copyWith(discoveryRange: r),
                        );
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
                  Text(
                    store.isSignedIn ? 'Account' : 'Demo controls',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 10),
                  if (!store.isSignedIn) ...[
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
                  ],
                  if (store.supabaseEnabled) ...[
                    if (store.isSignedIn)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await store.signOut();
                          messenger.showSnackBar(
                            SnackBar(content: Text('Signed out')),
                          );
                        },
                        icon: Icon(Icons.logout, size: 17),
                        label: Text('Sign out'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => _showOtpSheet(context, store),
                        icon: Icon(Icons.verified_user_outlined, size: 17),
                        label: Text('Sign in with Email OTP'),
                      ),
                    SizedBox(height: 8),
                  ],
                  Text(
                    store.supabaseEnabled
                        ? (store.isSignedIn
                            ? 'Live mode: synced with Supabase Postgres & Realtime.'
                            : 'Supabase connected — sign in with Email OTP for live data.')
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

  Future<void> _showOtpSheet(BuildContext context, AppStore store) async {
    final emailCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    var sent = false;
    var busy = false;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sent ? 'Enter 6-digit code' : 'Sign in with Email OTP',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                sent
                    ? 'We sent a code to ${emailCtrl.text.trim()}.'
                    : 'Use a college or work email to earn a server-verified ✓ badge.',
                style: TextStyle(fontSize: 12, color: MitraColors.muted),
              ),
              SizedBox(height: 12),
              if (!sent)
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email address',
                    hintText: 'you@company.com or you@college.ac.in',
                  ),
                )
              else
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: '6-digit code'),
                ),
              if (error != null) ...[
                SizedBox(height: 8),
                Text(error!, style: TextStyle(color: MitraColors.danger, fontSize: 12)),
              ],
              SizedBox(height: 12),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final nav = Navigator.of(ctx);
                        final messenger = ScaffoldMessenger.of(context);
                        setSheet(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          if (!sent) {
                            await store.sendEmailOtp(emailCtrl.text);
                            setSheet(() => sent = true);
                          } else {
                            await store.verifyEmailOtp(emailCtrl.text, codeCtrl.text);
                            nav.pop();
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  store.needsOnboarding
                                      ? 'Signed in! Complete your profile to get started.'
                                      : 'Signed in to Supabase!',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          setSheet(() => error = e.toString());
                        } finally {
                          setSheet(() => busy = false);
                        }
                      },
                child: Text(busy
                    ? 'Please wait...'
                    : sent
                        ? 'Verify & Sign In'
                        : 'Send Code'),
              ),
            ],
          ),
        ),
      ),
    );
    emailCtrl.dispose();
    codeCtrl.dispose();
  }
}
