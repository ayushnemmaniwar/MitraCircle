import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_store.dart';
import '../data/mock_data.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  final AppStore store;

  const EditProfileScreen({required this.store});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _genderOptions = [
    'Prefer not to say',
    'Woman',
    'Man',
    'Non-binary',
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _localityCtrl;
  late final TextEditingController _pincodeCtrl;
  late final TextEditingController _hometownCtrl;
  late final TextEditingController _schoolCtrl;
  late final TextEditingController _collegeCtrl;
  late final TextEditingController _gradYearCtrl;
  late final TextEditingController _professionCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _prevCompanyCtrl;
  late String _gender;
  late final Set<String> _languages;
  late final Set<String> _interests;
  PickedAvatar? _pendingAvatar;
  bool _removeAvatar = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.store.currentUser;
    _nameCtrl = TextEditingController(text: p.name);
    _ageCtrl = TextEditingController(text: p.age?.toString() ?? '');
    _bioCtrl = TextEditingController(text: p.bio);
    _cityCtrl = TextEditingController(text: p.city);
    _localityCtrl = TextEditingController(text: p.locality);
    _pincodeCtrl = TextEditingController(text: p.pincode);
    _hometownCtrl = TextEditingController(text: p.hometown);
    _schoolCtrl = TextEditingController(text: p.school);
    _collegeCtrl = TextEditingController(text: p.college);
    _gradYearCtrl = TextEditingController(text: p.graduationYear);
    _professionCtrl = TextEditingController(text: p.profession);
    _companyCtrl = TextEditingController(text: p.company);
    _prevCompanyCtrl = TextEditingController(text: p.previousCompany);
    _gender = _genderOptions.contains(p.gender) ? p.gender : 'Prefer not to say';
    _languages = Set<String>.from(p.languages.isEmpty ? ['English'] : p.languages);
    _interests = Set<String>.from(p.interests);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    _localityCtrl.dispose();
    _pincodeCtrl.dispose();
    _hometownCtrl.dispose();
    _schoolCtrl.dispose();
    _collegeCtrl.dispose();
    _gradYearCtrl.dispose();
    _professionCtrl.dispose();
    _companyCtrl.dispose();
    _prevCompanyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final existingHasPhoto =
        !_removeAvatar &&
        (_pendingAvatar != null || widget.store.currentUser.avatar.isNotEmpty);
    final result = await showAvatarPickerSheet(
      context,
      hasExistingPhoto: existingHasPhoto,
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.action == AvatarAction.remove) {
        _pendingAvatar = null;
        _removeAvatar = true;
      } else if (result.image != null) {
        _pendingAvatar = result.image;
        _removeAvatar = false;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    final pincode = _pincodeCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
    final ageRaw = _ageCtrl.text.trim();

    if (name.length < 2) {
      setState(() => _error = 'Name must be at least 2 characters.');
      return;
    }
    if (city.isEmpty) {
      setState(() => _error = 'Current city is required.');
      return;
    }
    if (!isValidOptionalPincode(pincode)) {
      setState(() => _error = 'Enter a valid 6-digit pincode or leave it blank.');
      return;
    }
    if (bio.length > 400) {
      setState(() => _error = 'Bio must be 400 characters or fewer.');
      return;
    }
    int? parsedAge;
    if (ageRaw.isNotEmpty) {
      parsedAge = int.tryParse(ageRaw);
      if (parsedAge == null || parsedAge < 18 || parsedAge > 100) {
        setState(() => _error = 'Age must be between 18 and 100 (or leave blank).');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final existing = widget.store.currentUser;

    String avatarUrl = _removeAvatar ? '' : existing.avatar;
    if (_pendingAvatar != null && widget.store.isSignedIn) {
      final uploaded = await widget.store.uploadAvatarBytes(
        _pendingAvatar!.bytes,
        ext: _pendingAvatar!.ext,
        contentType: _pendingAvatar!.contentType,
      );
      if (uploaded.error != null || uploaded.url == null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = uploaded.error ?? 'Could not upload photo.';
        });
        return;
      }
      avatarUrl = uploaded.url!;
    } else if (_removeAvatar && widget.store.isSignedIn) {
      await widget.store.removeAvatar();
    }

    // Construct a fresh Profile so clearing optional fields (like age) persists as null/empty.
    final updated = Profile(
      id: existing.id,
      name: name,
      email: existing.email,
      age: parsedAge,
      gender: _gender,
      bio: bio,
      city: city,
      locality: _localityCtrl.text.trim(),
      pincode: pincode,
      hometown: _hometownCtrl.text.trim(),
      discoveryRange: existing.discoveryRange,
      school: _schoolCtrl.text.trim(),
      college: _collegeCtrl.text.trim(),
      graduationYear: _gradYearCtrl.text.trim(),
      company: _companyCtrl.text.trim(),
      previousCompany: _prevCompanyCtrl.text.trim(),
      profession: _professionCtrl.text.trim(),
      languages: _languages.toList(),
      interests: _interests.toList(),
      avatar: avatarUrl,
      joinedAt: existing.joinedAt,
      internalProximityHint: existing.internalProximityHint,
      visible: existing.visible,
      verified: existing.verified,
      verifiedBy: existing.verifiedBy,
      whoCanSee: existing.whoCanSee,
      hideCompanyUntilConnected: existing.hideCompanyUntilConnected,
    );

    final err = await widget.store.saveProfile(updated);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }

    nav.pop();
    messenger.showSnackBar(
      SnackBar(content: Text('Profile saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.store.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _saving ? null : _pickPhoto,
                    child: _pendingAvatar != null
                        ? ClipOval(
                            child: Image.memory(
                              _pendingAvatar!.bytes,
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                            ),
                          )
                        : MitraAvatar(
                            profile: _removeAvatar
                                ? existing.copyWith(avatar: '')
                                : existing,
                            size: 58,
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
                            _pendingAvatar != null ||
                                    (!_removeAvatar &&
                                        existing.avatar.isNotEmpty)
                                ? 'Change photo'
                                : 'Add profile photo',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          existing.email.isEmpty ? 'No email set' : existing.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: MitraColors.muted,
                          ),
                        ),
                        SizedBox(height: 4),
                        VerifiedBadge(profile: existing, showDetail: true),
                      ],
                    ),
                  ),
                  Icon(Icons.lock_outline, size: 17, color: MitraColors.muted),
                ],
              ),
            ),
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined,
                  size: 15, color: MitraColors.violetDark),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Adding a photo, bio, college, company, and interests gives your profile better reach.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: MitraColors.muted,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          _sectionTitle('Basics'),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Full name'),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Age',
                    hintText: '18–100',
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _gender,
                  decoration: InputDecoration(labelText: 'Gender'),
                  items: _genderOptions
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _gender = v);
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            maxLength: 400,
            decoration: InputDecoration(
              labelText: 'Short bio',
              hintText: 'Share a bit about yourself and what brings you here',
            ),
          ),
          SizedBox(height: 14),
          _sectionTitle('Location (no exact address stored)'),
          TextField(
            controller: _cityCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Current city'),
          ),
          SizedBox(height: 12),
          TextField(
            controller: _localityCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'General area / locality',
              hintText: 'e.g. Kondapur, Madhapur',
            ),
          ),
          SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: localityOptions
                  .map(
                    (loc) => Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(loc, style: TextStyle(fontSize: 11.5)),
                        onPressed: () =>
                            setState(() => _localityCtrl.text = loc),
                      ),
                    ),
                  )
                  .toList(),
            ),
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
            controller: _hometownCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Hometown (optional)'),
          ),
          SizedBox(height: 18),
          _sectionTitle('Education & work'),
          TextField(
            controller: _collegeCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'College'),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _schoolCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: 'School'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _gradYearCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Batch',
                    hintText: '2022',
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          TextField(
            controller: _professionCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Profession / role'),
          ),
          SizedBox(height: 12),
          TextField(
            controller: _companyCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Current company'),
          ),
          SizedBox(height: 12),
          TextField(
            controller: _prevCompanyCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Previous company'),
          ),
          SizedBox(height: 18),
          _sectionTitle('Languages'),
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
          SizedBox(height: 18),
          _sectionTitle('Interests (up to 3)'),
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
          if (_error != null) ...[
            SizedBox(height: 14),
            Text(_error!, style: TextStyle(color: MitraColors.danger)),
          ],
          SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(Icons.check, size: 18),
            label: Text(_saving ? 'Saving...' : 'Save changes'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: MitraColors.ink,
          ),
        ),
      );
}
