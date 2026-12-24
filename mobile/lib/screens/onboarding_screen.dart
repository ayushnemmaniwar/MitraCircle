import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_store.dart';
import '../data/mock_data.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  final AppStore store;
  final bool requiredFirstTime;

  const OnboardingScreen({
    required this.store,
    this.requiredFirstTime = false,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 1;
  bool _saving = false;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _pincodeCtrl;
  late final TextEditingController _collegeCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _hometownCtrl;
  late String _locality;
  late String _gender;
  late WhoCanSee _whoCanSee;
  late final Set<String> _languages;
  late final Set<String> _interests;
  PickedAvatar? _pendingAvatar;
  String? _error;

  @override
  void initState() {
    super.initState();
    final me = widget.store.currentUser;
    final prefillFromAuth = widget.requiredFirstTime || widget.store.isSignedIn;
    _nameCtrl = TextEditingController(
      text: prefillFromAuth ? me.name : '',
    );
    _emailCtrl = TextEditingController(
      text: prefillFromAuth ? me.email : '',
    );
    _cityCtrl = TextEditingController(
      text: prefillFromAuth && me.city.isNotEmpty ? me.city : 'Hyderabad',
    );
    _pincodeCtrl = TextEditingController(
      text: prefillFromAuth ? me.pincode : '',
    );
    _collegeCtrl = TextEditingController(
      text: prefillFromAuth ? me.college : '',
    );
    _companyCtrl = TextEditingController(
      text: prefillFromAuth ? me.company : '',
    );
    _hometownCtrl = TextEditingController(
      text: prefillFromAuth ? me.hometown : '',
    );
    _locality = prefillFromAuth && localityOptions.contains(me.locality)
        ? me.locality
        : localityOptions.first;
    const validGenders = ['Prefer not to say', 'Woman', 'Man', 'Non-binary'];
    _gender = prefillFromAuth && validGenders.contains(me.gender)
        ? me.gender
        : 'Prefer not to say';
    _whoCanSee = prefillFromAuth ? me.whoCanSee : WhoCanSee.everyone;
    _languages = prefillFromAuth && me.languages.isNotEmpty
        ? Set<String>.from(me.languages)
        : {'English'};
    _interests = prefillFromAuth ? Set<String>.from(me.interests) : {};
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _pincodeCtrl.dispose();
    _collegeCtrl.dispose();
    _companyCtrl.dispose();
    _hometownCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final result = await showAvatarPickerSheet(
      context,
      hasExistingPhoto: _pendingAvatar != null,
    );
    if (result == null || !mounted) return;
    setState(() {
      _pendingAvatar =
          result.action == AvatarAction.remove ? null : result.image;
    });
  }

  Future<void> _next() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final city = _cityCtrl.text.trim();

    if (_step == 1) {
      if (name.length < 2 || !email.contains('@') || city.isEmpty) {
        setState(
          () => _error =
              'Enter your name (min 2 letters), a valid email, and city.',
        );
        return;
      }
      setState(() {
        _error = null;
        _step = 2;
      });
      return;
    }

    final pincode = _pincodeCtrl.text.trim();
    if (!isValidOptionalPincode(pincode)) {
      setState(() => _error = 'Enter a valid 6-digit pincode or leave it blank.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final existing = widget.store.currentUser;
    final verification = detectVerification(email);
    final profile = Profile(
      id: widget.store.isSignedIn
          ? existing.id
          : 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email.toLowerCase(),
      age: widget.store.isSignedIn ? existing.age : null,
      gender: _gender,
      bio: widget.store.isSignedIn ? existing.bio : '',
      city: city,
      locality: _locality,
      pincode: pincode,
      hometown: _hometownCtrl.text.trim(),
      school: widget.store.isSignedIn ? existing.school : '',
      college: _collegeCtrl.text.trim(),
      graduationYear: widget.store.isSignedIn ? existing.graduationYear : '',
      company: _companyCtrl.text.trim(),
      previousCompany: widget.store.isSignedIn ? existing.previousCompany : '',
      profession: widget.store.isSignedIn ? existing.profession : '',
      languages: _languages.toList(),
      interests: _interests.toList(),
      avatar: widget.store.isSignedIn ? existing.avatar : '',
      joinedAt: widget.store.isSignedIn ? existing.joinedAt : DateTime.now(),
      visible: widget.store.isSignedIn ? existing.visible : true,
      verified: verification.verified,
      verifiedBy: verification.verifiedBy,
      whoCanSee: _whoCanSee,
      hideCompanyUntilConnected:
          widget.store.isSignedIn ? existing.hideCompanyUntilConnected : false,
      discoveryRange:
          widget.store.isSignedIn ? existing.discoveryRange : 'Nearby',
    );

    final err = await widget.store.completeOnboarding(profile);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }

    if (_pendingAvatar != null && widget.store.isSignedIn) {
      final photoErr = await widget.store.updateAvatar(
        _pendingAvatar!.bytes,
        ext: _pendingAvatar!.ext,
        contentType: _pendingAvatar!.contentType,
      );
      if (photoErr != null && mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Profile saved, but photo failed: $photoErr')),
        );
      }
    }

    final saved = widget.store.currentUser;
    if (!widget.requiredFirstTime && nav.canPop()) {
      nav.pop();
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved.verified && saved.verifiedBy.isNotEmpty
              ? 'Welcome! Verified via ${saved.verifiedBy}.'
              : 'Welcome, ${saved.name.split(' ').first}!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = detectVerification(_emailCtrl.text);
    final emailLocked = widget.store.isSignedIn;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.requiredFirstTime,
        title: Text(
          widget.requiredFirstTime
              ? 'Finish setup · Step $_step of 2'
              : 'Step $_step of 2',
        ),
        actions: [
          if (widget.requiredFirstTime)
            TextButton(
              onPressed: _saving
                  ? null
                  : () async {
                      await widget.store.signOut();
                    },
              child: Text('Sign out'),
            ),
        ],
      ),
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
                : 'Optional fields help too — more complete profiles get better matches and more reach.',
            style: TextStyle(fontSize: 13, color: MitraColors.muted),
          ),
          SizedBox(height: 18),
          if (_step == 1) ...[
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'Full name'),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              readOnly: emailLocked,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: emailLocked
                    ? 'Verified login email'
                    : 'Email (use college/work email for a ✓ badge)',
                hintText: 'you@company.com or you@college.edu',
                suffixIcon: emailLocked
                    ? Icon(Icons.lock_outline, size: 18, color: MitraColors.muted)
                    : null,
              ),
            ),
            if (_emailCtrl.text.contains('@')) ...[
              SizedBox(height: 6),
              Text(
                hint.verified
                    ? '✓ Eligible for ${hint.verifiedBy} verification badge'
                    : 'Personal email — unverified badge unless using college/work email.',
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
              textCapitalization: TextCapitalization.words,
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
            Row(
              children: [
                GestureDetector(
                  onTap: _saving ? null : _pickPhoto,
                  child: _pendingAvatar != null
                      ? ClipOval(
                          child: Image.memory(
                            _pendingAvatar!.bytes,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          ),
                        )
                      : MitraAvatar(
                          profile: widget.store.currentUser,
                          size: 60,
                        ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton.icon(
                        onPressed: _saving ? null : _pickPhoto,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: Icon(Icons.camera_alt_outlined, size: 17),
                        label: Text(
                          _pendingAvatar != null
                              ? 'Change photo'
                              : 'Add profile photo (optional)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'JPG, PNG, or WebP · max 2 MB',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: MitraColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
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
              controller: _pincodeCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'Pincode (optional)',
                hintText: '6-digit pincode',
                helperText:
                    'Used for same postal area matching; never shown to others.',
              ),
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
                  onPressed: _saving ? null : () => setState(() => _step = 1),
                  child: Text('Back'),
                ),
                SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _next,
                  child: Text(
                    _saving
                        ? 'Saving...'
                        : _step == 1
                            ? 'Continue'
                            : 'Find my circle',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
