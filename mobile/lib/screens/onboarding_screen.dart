import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/mock_data.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';

class OnboardingScreen extends StatefulWidget {
  final AppStore store;

  const OnboardingScreen({required this.store});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 1;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Hyderabad');
  final _collegeCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _hometownCtrl = TextEditingController();
  String _locality = 'Kondapur';
  String _gender = 'Prefer not to say';
  WhoCanSee _whoCanSee = WhoCanSee.everyone;
  final Set<String> _languages = {'English'};
  final Set<String> _interests = {};
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _collegeCtrl.dispose();
    _companyCtrl.dispose();
    _hometownCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 1) {
      if (_nameCtrl.text.trim().isEmpty ||
          !_emailCtrl.text.contains('@') ||
          _cityCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Enter your name, a valid email, and city.');
        return;
      }
      setState(() {
        _error = null;
        _step = 2;
      });
      return;
    }

    final verification = detectVerification(_emailCtrl.text);
    final profile = Profile(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      gender: _gender,
      city: _cityCtrl.text.trim(),
      locality: _locality,
      hometown: _hometownCtrl.text.trim(),
      college: _collegeCtrl.text.trim(),
      company: _companyCtrl.text.trim(),
      languages: _languages.toList(),
      interests: _interests.toList(),
      joinedAt: DateTime.now(),
      verified: verification.verified,
      verifiedBy: verification.verifiedBy,
      whoCanSee: _whoCanSee,
    );
    widget.store.registerUser(profile);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          verification.verified
              ? 'Welcome! Verified via ${verification.verifiedBy}.'
              : 'Welcome, ${profile.name.split(' ').first}!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = detectVerification(_emailCtrl.text);

    return Scaffold(
      appBar: AppBar(title: Text('Step $_step of 2')),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          LinearProgressIndicator(
            value: _step == 1 ? 0.5 : 1.0,
            minHeight: 6,
            borderRadius: BorderRadius.circular(999),
            backgroundColor: MitraColors.line,
            color: MitraColors.violet,
          ),
          SizedBox(height: 18),
          Text(
            _step == 1 ? 'Let’s get you started' : 'A few quick details',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 4),
          Text(
            _step == 1
                ? 'No exact address or religion required.'
                : 'Just enough to find familiar faces safely.',
            style: TextStyle(fontSize: 13, color: MitraColors.muted),
          ),
          SizedBox(height: 18),
          if (_step == 1) ...[
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: 'Full name'),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Email (use college/work email for a ✓ badge)',
                hintText: 'you@company.com or you@college.edu',
              ),
            ),
            if (_emailCtrl.text.contains('@')) ...[
              SizedBox(height: 6),
              Text(
                hint.verified
                    ? '✓ Eligible for ${hint.verifiedBy} verification badge'
                    : 'Personal email — you can verify college/work email later.',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: hint.verified ? MitraColors.green : MitraColors.muted,
                ),
              ),
            ],
            SizedBox(height: 12),
            TextField(
              controller: _cityCtrl,
              decoration: InputDecoration(labelText: 'Current city'),
            ),
            SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: InputDecoration(labelText: 'Gender (optional)'),
              items: ['Prefer not to say', 'Woman', 'Man', 'Non-binary']
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _gender = v);
              },
            ),
          ] else ...[
            DropdownButtonFormField<String>(
              initialValue: _locality,
              decoration: InputDecoration(
                  labelText: 'General area (no exact address)'),
              items: localityOptions
                  .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _locality = v);
              },
            ),
            SizedBox(height: 12),
            TextField(
              controller: _collegeCtrl,
              decoration: InputDecoration(labelText: 'College (optional)'),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _companyCtrl,
              decoration: InputDecoration(labelText: 'Company (optional)'),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _hometownCtrl,
              decoration: InputDecoration(labelText: 'Hometown (optional)'),
            ),
            SizedBox(height: 12),
            DropdownButtonFormField<WhoCanSee>(
              initialValue: _whoCanSee,
              decoration: InputDecoration(labelText: 'Who can see my profile?'),
              items: WhoCanSee.values
                  .map((w) => DropdownMenuItem(value: w, child: Text(w.label)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _whoCanSee = v);
              },
            ),
            SizedBox(height: 14),
            Text('Languages', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: languageOptions
                  .map(
                    (l) => FilterChip(
                      label: Text(l),
                      selected: _languages.contains(l),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _languages.add(l);
                        } else if (_languages.length > 1) {
                          _languages.remove(l);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 14),
            Text('Interests (pick up to 3)',
                style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: interestOptions
                  .map(
                    (i) => FilterChip(
                      label: Text(i),
                      selected: _interests.contains(i),
                      onSelected: (sel) => setState(() {
                        if (sel && _interests.length < 3) {
                          _interests.add(i);
                        } else {
                          _interests.remove(i);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (_error != null) ...[
            SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: MitraColors.danger)),
          ],
          SizedBox(height: 20),
          Row(
            children: [
              if (_step == 2) ...[
                OutlinedButton(
                  onPressed: () => setState(() => _step = 1),
                  child: Text('Back'),
                ),
                SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_step == 1 ? 'Continue' : 'Find my circle'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
