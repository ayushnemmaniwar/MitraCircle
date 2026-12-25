import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import '../services/push_service.dart';
import '../utils.dart';
import 'mock_data.dart';

/// Unified state store for MitraCircle.
/// Holds seeded local data for preview mode and wires to Supabase when
/// configured and signed in.
class AppStore extends ChangeNotifier {
  final bool supabaseEnabled;
  final bool mockDataPreview;
  Profile _currentUser = seedCurrentUser;
  List<Profile> _users = seedProfiles();
  List<ConnectionRequest> _requests = seedRequests();
  List<Conversation> _conversations = seedConversations();
  final Set<String> _blockedIds = {};
  List<BlockedUser> _blockedUsers = [];
  RealtimeChannel? _realtimeChannel;
  StreamSubscription<AuthState>? _authSub;
  int _counter = 100;
  bool _syncing = false;
  bool _needsOnboarding = false;
  bool _hasLoadedProfile = false;
  bool _locationMatchingEnabled = false;
  bool _locationMatchingBusy = false;
  int _authSessionGeneration = 0;
  String? _locationMatchingError;
  Map<String, String> _locationBands = {};
  Map<String, int> _locationOrder = {};
  String? _postalAreaError;

  AppStore({this.supabaseEnabled = false, this.mockDataPreview = false}) {
    if (supabaseEnabled) {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.signedIn) {
          _authSessionGeneration++;
          notifyListeners();
        }
        if (data.session != null) {
          refreshFromSupabase();
          _subscribeRealtime();
          unawaited(PushService.instance.syncTokenForCurrentUser());
        } else {
          _realtimeChannel?.unsubscribe();
          _realtimeChannel = null;
          _needsOnboarding = false;
          _hasLoadedProfile = false;
          _locationMatchingEnabled = false;
          _locationMatchingError = null;
          _locationBands.clear();
          _locationOrder.clear();
          _postalAreaError = null;
          _currentUser = _currentUser.copyWith(
            pincode: '',
            samePostalArea: false,
          );
          notifyListeners();
        }
      });
      if (isSignedIn) {
        refreshFromSupabase();
        _subscribeRealtime();
        unawaited(PushService.instance.syncTokenForCurrentUser());
      }
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }

  bool get isSignedIn =>
      supabaseEnabled && Supabase.instance.client.auth.currentUser != null;

  bool get isMockDataPreview => mockDataPreview && !supabaseEnabled;

  bool get isSyncing => _syncing;

  bool get hasLoadedProfile => _hasLoadedProfile || isMockDataPreview;

  bool get needsOnboarding =>
      isSignedIn && _hasLoadedProfile && _needsOnboarding;

  bool get locationMatchingEnabled => _locationMatchingEnabled;
  bool get locationMatchingBusy => _locationMatchingBusy;
  int get authSessionGeneration => _authSessionGeneration;
  String? get locationMatchingError => _locationMatchingError;
  Map<String, String> get locationBands => Map.unmodifiable(_locationBands);
  Map<String, int> get locationOrder => Map.unmodifiable(_locationOrder);
  String? get postalAreaError => _postalAreaError;

  Profile get currentUser => _currentUser;
  List<Profile> get allUsers => List.unmodifiable(_users);
  List<ConnectionRequest> get requests => List.unmodifiable(_requests);
  Set<String> get blockedIds => Set.unmodifiable(_blockedIds);
  List<BlockedUser> get blockedUsers => List.unmodifiable(_blockedUsers);

  List<Profile> get visibleUsers => _users
      .where((u) => canViewerSeeProfile(_currentUser, u, _blockedIds))
      .toList();

  int get incomingRequestCount => _requests
      .where(
        (r) =>
            r.status == RequestStatus.pending &&
            r.toId == _currentUser.id &&
            !_blockedIds.contains(r.fromId),
      )
      .length;

  Set<String> get connectedIds => _requests
      .where(
        (r) =>
            r.status == RequestStatus.accepted &&
            (r.fromId == _currentUser.id || r.toId == _currentUser.id),
      )
      .map((r) => r.fromId == _currentUser.id ? r.toId : r.fromId)
      .where((id) => !_blockedIds.contains(id))
      .toSet();

  List<Conversation> get activeConversations => _conversations
      .where((c) => connectedIds.contains(c.participantId))
      .toList();

  bool isConnectedTo(String profileId) => connectedIds.contains(profileId);

  ConnectionRequest? pendingRequestWith(String profileId) {
    for (final r in _requests) {
      if (r.status == RequestStatus.pending &&
          ((r.fromId == _currentUser.id && r.toId == profileId) ||
              (r.toId == _currentUser.id && r.fromId == profileId))) {
        return r;
      }
    }
    return null;
  }

  Profile? findUser(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  String _nextId(String prefix) => '$prefix-${++_counter}';

  static const authRedirectUrl = 'io.mitracircle.app://login-callback/';

  Future<bool> signUpWithEmail(String email, String password) async {
    if (!supabaseEnabled) return false;
    final res = await Supabase.instance.client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      emailRedirectTo: kIsWeb ? null : authRedirectUrl,
    );
    if (res.session != null) {
      await refreshFromSupabase();
      _subscribeRealtime();
      return true;
    }
    return false;
  }

  Future<void> signInWithEmail(String email, String password) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await refreshFromSupabase();
    _subscribeRealtime();
  }

  Future<void> resendConfirmationEmail(String email) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.resend(
      type: OtpType.signup,
      email: email.trim().toLowerCase(),
      emailRedirectTo: kIsWeb ? null : authRedirectUrl,
    );
  }

  Future<void> signInWithGoogle() async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : authRedirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.resetPasswordForEmail(
      email.trim().toLowerCase(),
      redirectTo: kIsWeb ? null : authRedirectUrl,
    );
  }

  Future<void> sendEmailOtp(String email) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.signInWithOtp(
      email: email.trim().toLowerCase(),
      shouldCreateUser: true,
      emailRedirectTo: kIsWeb ? null : authRedirectUrl,
    );
  }

  Future<void> verifyEmailOtp(String email, String code) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.verifyOTP(
      email: email.trim().toLowerCase(),
      token: code.trim(),
      type: OtpType.email,
    );
    await refreshFromSupabase();
    _subscribeRealtime();
  }

  Future<void> signOut() async {
    if (!supabaseEnabled) return;
    await PushService.instance.unregisterCurrentToken();
    await _realtimeChannel?.unsubscribe();
    _realtimeChannel = null;
    _needsOnboarding = false;
    _hasLoadedProfile = false;
    _locationMatchingEnabled = false;
    _locationMatchingError = null;
    _locationBands.clear();
    _locationOrder.clear();
    _postalAreaError = null;
    _currentUser = _currentUser.copyWith(
      pincode: '',
      samePostalArea: false,
    );
    await Supabase.instance.client.auth.signOut();
    _requests = [];
    _conversations = [];
    _users = [];
    _blockedIds.clear();
    _blockedUsers = [];
    notifyListeners();
  }

  Future<void> refreshFromSupabase() async {
    if (!isSignedIn) return;
    _syncing = true;
    notifyListeners();
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser!.id;
    try {
      final profileRows = await client.from('public_profiles').select();
      final fetched = (profileRows as List)
          .map((row) => Profile.fromJson(Map<String, dynamic>.from(row as Map)))
          .toList();

      final me = fetched.where((p) => p.id == uid).firstOrNull;
      if (me != null) {
        _currentUser = me;
        _users = fetched;
        _needsOnboarding = false;
      } else {
        // First-time signed-in user: trigger onboarding with auth.uid + auth.email
        final email = (client.auth.currentUser!.email ?? '').toLowerCase();
        final verification = detectVerification(email);
        final fallbackName = email.contains('@')
            ? email.split('@').first.replaceAll('.', ' ')
            : '';
        _currentUser = Profile(
          id: uid,
          name: fallbackName,
          email: email,
          city: 'Hyderabad',
          locality: 'Kondapur',
          languages: ['English'],
          joinedAt: DateTime.now(),
          verified: verification.verified,
          verifiedBy: verification.verifiedBy,
        );
        _users = [_currentUser, ...fetched];
        _needsOnboarding = true;
      }
      _hasLoadedProfile = true;

      final blockRows = await client.from('blocks').select('blocked_id');
      _blockedIds
        ..clear()
        ..addAll(
          (blockRows as List).map((r) => (r as Map)['blocked_id'].toString()),
        );
      await _loadBlockedUsersFromRpc();

      final reqRows = await client
          .from('connection_requests')
          .select()
          .order('created_at', ascending: false);
      _requests = (reqRows as List).map((raw) {
        final r = Map<String, dynamic>.from(raw as Map);
        return ConnectionRequest(
          id: r['id'].toString(),
          fromId: r['from_id'].toString(),
          toId: r['to_id'].toString(),
          status: RequestStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => RequestStatus.pending,
          ),
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          note: (r['note'] as String?) ?? '',
        );
      }).toList();

      final msgRows = await client
          .from('messages')
          .select()
          .order('sent_at', ascending: true);
      final grouped = <String, List<ChatMessage>>{};
      for (final raw in (msgRows as List)) {
        final m = Map<String, dynamic>.from(raw as Map);
        final sender = m['sender_id'].toString();
        final recipient = m['recipient_id'].toString();
        final other = sender == uid ? recipient : sender;
        grouped
            .putIfAbsent(other, () => [])
            .add(
              ChatMessage(
                id: m['id'].toString(),
                senderId: sender,
                text: (m['body'] as String?) ?? '',
                sentAt: DateTime.parse(m['sent_at'] as String).toLocal(),
              ),
            );
      }
      _conversations = grouped.entries
          .map(
            (e) => Conversation(
              id: 'c-${e.key}',
              participantId: e.key,
              messages: e.value,
            ),
          )
          .toList();
      await _refreshLocationMatchingData();
      await _refreshPostalAreaData();
    } catch (e) {
      debugPrint('Supabase refresh failed: $e');
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> setLocationMatchingEnabled(bool enabled) async {
    if (!supabaseEnabled || !isSignedIn) {
      throw StateError('Sign in with Supabase to use location matching.');
    }
    if (_locationMatchingBusy) return;

    _locationMatchingBusy = true;
    _locationMatchingError = null;
    notifyListeners();
    try {
      if (enabled) {
        await _saveCurrentLocation();
      } else {
        await Supabase.instance.client.rpc('clear_my_location');
        _locationMatchingEnabled = false;
        _locationBands.clear();
        _locationOrder.clear();
      }
    } finally {
      _locationMatchingBusy = false;
      notifyListeners();
    }
  }

  Future<void> requestLocationPermissionOnLogin() async {
    if (!supabaseEnabled || !isSignedIn || _locationMatchingEnabled) return;

    var permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.denied &&
        permission != LocationPermission.unableToDetermine) {
      return;
    }

    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    await setLocationMatchingEnabled(true);
  }

  Future<void> refreshMyLocation() async {
    if (!_locationMatchingEnabled) {
      throw StateError(
        'Turn on location matching before updating your location.',
      );
    }
    if (_locationMatchingBusy) return;

    _locationMatchingBusy = true;
    _locationMatchingError = null;
    notifyListeners();
    try {
      await _saveCurrentLocation();
    } finally {
      _locationMatchingBusy = false;
      notifyListeners();
    }
  }

  Future<void> _saveCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Turn on location services to enable nearby matching.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission is blocked. Allow it in your device or browser settings.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    await Supabase.instance.client.rpc(
      'save_my_location',
      params: {
        'p_latitude': position.latitude,
        'p_longitude': position.longitude,
      },
    );
    _locationMatchingEnabled = true;
    await _refreshLocationBands();
  }

  Future<void> _refreshLocationMatchingData() async {
    try {
      final enabled = await Supabase.instance.client.rpc(
        'my_location_matching_enabled',
      ) as bool?;
      _locationMatchingEnabled = enabled ?? false;
      if (_locationMatchingEnabled) {
        await _refreshLocationBands();
      } else {
        _locationBands.clear();
        _locationOrder.clear();
      }
      _locationMatchingError = null;
    } catch (e) {
      _locationMatchingEnabled = false;
      _locationBands.clear();
      _locationOrder.clear();
      _locationMatchingError =
          'Location matching is unavailable. Check the Supabase setup.';
      debugPrint('Supabase location matching refresh failed: $e');
    }
  }

  Future<void> _refreshLocationBands() async {
    final rows =
        await Supabase.instance.client.rpc('get_my_location_bands') as List;
    final bands = <String, String>{};
    final order = <String, int>{};
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final profileId = row['profile_id'].toString();
      bands[profileId] = row['proximity_band'] as String;
      final distanceOrder = row['distance_order'];
      if (distanceOrder is num) {
        order[profileId] = distanceOrder.toInt();
      }
    }
    _locationBands = bands;
    _locationOrder = order;
  }

  Future<void> _refreshPostalAreaData() async {
    try {
      final client = Supabase.instance.client;
      final rawPincode =
          (await client.rpc('get_my_pincode')) as String?;
      final pincode = rawPincode ?? '';
      final rows = await client.rpc('get_my_postal_area_matches') as List;
      final matches =
          rows.map((raw) => (raw as Map)['profile_id'].toString()).toSet();

      _currentUser = _currentUser.copyWith(
        pincode: pincode,
        samePostalArea: false,
      );
      _users = _users
          .map(
            (profile) => profile.copyWith(
              samePostalArea: matches.contains(profile.id),
            ),
          )
          .toList();
      _postalAreaError = null;
    } on PostgrestException catch (e) {
      _postalAreaError =
          'Pincode matching is unavailable. Check the Supabase migration.';
      _users = _users
          .map((profile) => profile.copyWith(samePostalArea: false))
          .toList();
      debugPrint('Supabase pincode matching refresh failed: $e');
    }
  }

  void _subscribeRealtime() {
    if (!isSignedIn) return;
    _realtimeChannel?.unsubscribe();
    final client = Supabase.instance.client;
    _realtimeChannel = client
        .channel('mitracircle-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (_) => refreshFromSupabase(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'connection_requests',
          callback: (_) => refreshFromSupabase(),
        )
        .subscribe();
  }

  Future<String?> sendRequest(Profile target, String note) async {
    final trimmed = note.trim();
    if (trimmed.length < 8) return 'Add a short intro (at least a few words).';

    if (isSignedIn) {
      try {
        final row = await Supabase.instance.client
            .from('connection_requests')
            .insert({
              'from_id': _currentUser.id,
              'to_id': target.id,
              'note': trimmed,
            })
            .select()
            .single();
        _requests = [
          ConnectionRequest(
            id: row['id'].toString(),
            fromId: _currentUser.id,
            toId: target.id,
            status: RequestStatus.pending,
            createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
            note: trimmed,
          ),
          ..._requests,
        ];
        notifyListeners();
        return null;
      } on PostgrestException catch (e) {
        return e.message;
      } catch (e) {
        return 'Could not send request: $e';
      }
    }

    final req = ConnectionRequest(
      id: _nextId('req'),
      fromId: _currentUser.id,
      toId: target.id,
      status: RequestStatus.pending,
      createdAt: DateTime.now(),
      note: trimmed,
    );
    _requests = [..._requests, req];
    notifyListeners();
    return null;
  }

  Future<void> updateRequestStatus(
    String requestId,
    RequestStatus status,
  ) async {
    ConnectionRequest? target;
    _requests = _requests.map((r) {
      if (r.id == requestId) {
        target = r.copyWith(status: status);
        return target!;
      }
      return r;
    }).toList();
    if (status == RequestStatus.accepted && target != null) {
      final otherId = target!.fromId == _currentUser.id
          ? target!.toId
          : target!.fromId;
      ensureConversation(otherId);
    }
    notifyListeners();

    if (isSignedIn) {
      try {
        await Supabase.instance.client
            .from('connection_requests')
            .update({'status': status.name})
            .eq('id', requestId);
      } catch (e) {
        debugPrint('Supabase updateRequestStatus failed: $e');
      }
    }
  }

  void ensureConversation(String participantId) {
    if (!_conversations.any((c) => c.participantId == participantId)) {
      _conversations = [
        ..._conversations,
        Conversation(
          id: 'c-$participantId',
          participantId: participantId,
          messages: [],
        ),
      ];
      notifyListeners();
    }
  }

  Future<void> sendMessage(String participantId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty || !isConnectedTo(participantId)) return;
    ensureConversation(participantId);
    final msg = ChatMessage(
      id: _nextId('m'),
      senderId: _currentUser.id,
      text: clean,
      sentAt: DateTime.now(),
    );
    _conversations = _conversations.map((c) {
      if (c.participantId == participantId) {
        return c.copyWith(messages: [...c.messages, msg]);
      }
      return c;
    }).toList();
    notifyListeners();

    if (isSignedIn) {
      try {
        await Supabase.instance.client.from('messages').insert({
          'sender_id': _currentUser.id,
          'recipient_id': participantId,
          'body': clean,
        });
      } catch (e) {
        debugPrint('Supabase sendMessage failed: $e');
      }
    }
  }

  Future<void> _loadBlockedUsersFromRpc() async {
    if (!isSignedIn) return;
    try {
      final rows = await Supabase.instance.client.rpc('get_my_blocked_users');
      _blockedUsers = (rows as List)
          .map((r) => BlockedUser.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('Loading blocked users failed: $e');
    }
  }

  Future<void> refreshBlockedUsers() async {
    if (isSignedIn) {
      await _loadBlockedUsersFromRpc();
      notifyListeners();
    }
  }

  Future<String?> disconnectUser(String otherUserId) async {
    final matches = _requests.where(
      (r) =>
          r.status == RequestStatus.accepted &&
          ((r.fromId == _currentUser.id && r.toId == otherUserId) ||
              (r.toId == _currentUser.id && r.fromId == otherUserId)),
    );
    if (matches.isEmpty) return 'Connection not found.';
    final ids = matches.map((r) => r.id).toList();

    if (isSignedIn) {
      try {
        for (final reqId in ids) {
          await Supabase.instance.client
              .from('connection_requests')
              .update({'status': RequestStatus.cancelled.name})
              .eq('id', reqId);
        }
      } on PostgrestException catch (e) {
        return e.message;
      } catch (e) {
        return 'Could not disconnect: $e';
      }
    }

    _requests = _requests
        .map(
          (r) => ids.contains(r.id)
              ? r.copyWith(status: RequestStatus.cancelled)
              : r,
        )
        .toList();
    _conversations = _conversations
        .where((c) => c.participantId != otherUserId)
        .toList();
    notifyListeners();
    return null;
  }

  Future<void> blockUser(String userId) async {
    final existing = findUser(userId);
    _blockedIds.add(userId);
    if (!_blockedUsers.any((b) => b.id == userId)) {
      _blockedUsers = [
        BlockedUser(
          id: userId,
          name: existing?.name ?? 'User',
          avatar: existing?.avatar ?? '',
          blockedAt: DateTime.now(),
        ),
        ..._blockedUsers,
      ];
    }
    _requests = _requests.map((r) {
      if ((r.status == RequestStatus.pending ||
              r.status == RequestStatus.accepted) &&
          (r.fromId == userId || r.toId == userId)) {
        return r.copyWith(status: RequestStatus.rejected);
      }
      return r;
    }).toList();
    notifyListeners();

    if (isSignedIn) {
      try {
        await Supabase.instance.client.from('blocks').insert({
          'blocker_id': _currentUser.id,
          'blocked_id': userId,
        });
        await _loadBlockedUsersFromRpc();
        notifyListeners();
      } catch (e) {
        debugPrint('Supabase blockUser failed: $e');
      }
    }
  }

  Future<String?> unblockUser(String userId) async {
    if (isSignedIn) {
      try {
        await Supabase.instance.client
            .from('blocks')
            .delete()
            .eq('blocker_id', _currentUser.id)
            .eq('blocked_id', userId);
      } on PostgrestException catch (e) {
        return e.message;
      } catch (e) {
        return 'Could not unblock user: $e';
      }
    }

    _blockedIds.remove(userId);
    _blockedUsers = _blockedUsers.where((b) => b.id != userId).toList();
    notifyListeners();
    if (isSignedIn) {
      await refreshFromSupabase();
    }
    return null;
  }

  Future<void> reportUser(
    String userId, {
    String reason = 'Safety concern',
  }) async {
    if (isSignedIn) {
      try {
        await Supabase.instance.client.from('reports').insert({
          'reporter_id': _currentUser.id,
          'reported_id': userId,
          'reason': reason,
        });
      } catch (e) {
        debugPrint('Supabase reportUser failed: $e');
      }
    }
  }

  Future<String?> saveProfile(Profile updated) async {
    if (isSignedIn) {
      final authUser = Supabase.instance.client.auth.currentUser!;
      final payload = Profile(
        id: authUser.id,
        name: updated.name.trim(),
        email: (authUser.email ?? updated.email).trim().toLowerCase(),
        age: updated.age,
        gender: updated.gender,
        bio: updated.bio.trim(),
        city: updated.city.trim(),
        locality: updated.locality.trim(),
        pincode: updated.pincode.trim(),
        hometown: updated.hometown.trim(),
        discoveryRange: updated.discoveryRange,
        school: updated.school.trim(),
        college: updated.college.trim(),
        graduationYear: updated.graduationYear.trim(),
        company: updated.company.trim(),
        previousCompanies: updated.previousCompanies
            .map((company) => company.trim())
            .where((company) => company.isNotEmpty)
            .toList(),
        profession: updated.profession.trim(),
        languages: updated.languages,
        interests: updated.interests,
        avatar: updated.avatar,
        joinedAt: updated.joinedAt,
        internalProximityHint: updated.internalProximityHint,
        visible: updated.visible,
        verified: updated.verified,
        verifiedBy: updated.verifiedBy,
        whoCanSee: updated.whoCanSee,
        hideCompanyUntilConnected: updated.hideCompanyUntilConnected,
      );
      try {
        final client = Supabase.instance.client;
        await client.from('profiles').upsert(payload.toDbJson());
        if (payload.pincode.isNotEmpty || _currentUser.pincode.isNotEmpty) {
          try {
            await client.rpc(
              'save_my_pincode',
              params: {'p_pincode': payload.pincode},
            );
          } on PostgrestException catch (e) {
            await refreshFromSupabase();
            return 'Profile saved, but pincode could not be updated: ${e.message}';
          } catch (e) {
            await refreshFromSupabase();
            return 'Profile saved, but pincode could not be updated: $e';
          }
        }
        await refreshFromSupabase();
        _needsOnboarding = false;
        notifyListeners();
        unawaited(PushService.instance.syncTokenForCurrentUser());
        return null;
      } on PostgrestException catch (e) {
        return e.message;
      } catch (e) {
        return 'Could not save profile: $e';
      }
    }

    _currentUser = updated;
    _users = _users.map((u) => u.id == updated.id ? updated : u).toList();
    if (!_users.any((u) => u.id == updated.id)) {
      _users = [updated, ..._users];
    }
    notifyListeners();
    return null;
  }

  Future<String?> completeOnboarding(Profile profile) async {
    if (isSignedIn) {
      return saveProfile(profile);
    }
    registerUser(profile);
    return null;
  }

  Future<({String? url, String? error})> uploadAvatarBytes(
    Uint8List bytes, {
    required String ext,
    required String contentType,
  }) async {
    if (!isSignedIn) {
      return (url: null, error: 'Sign in first to upload a profile photo.');
    }
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser!.id;
    final path = '$uid/avatar.$ext';
    try {
      await client.storage
          .from('avatars')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: contentType,
              cacheControl: '3600',
            ),
          );
      final publicUrl = client.storage.from('avatars').getPublicUrl(path);
      final busted = '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
      return (url: busted, error: null);
    } on StorageException catch (e) {
      return (url: null, error: e.message);
    } catch (e) {
      return (url: null, error: 'Could not upload photo: $e');
    }
  }

  Future<String?> updateAvatar(
    Uint8List bytes, {
    required String ext,
    required String contentType,
  }) async {
    final res = await uploadAvatarBytes(
      bytes,
      ext: ext,
      contentType: contentType,
    );
    if (res.error != null || res.url == null) {
      return res.error ?? 'Could not upload photo.';
    }
    return saveProfile(_currentUser.copyWith(avatar: res.url));
  }

  Future<String?> removeAvatar() async {
    if (isSignedIn) {
      final client = Supabase.instance.client;
      final uid = client.auth.currentUser!.id;
      try {
        await client.storage.from('avatars').remove([
          '$uid/avatar.jpg',
          '$uid/avatar.png',
          '$uid/avatar.webp',
        ]);
      } catch (_) {
        // Best-effort storage cleanup; still clear profile URL.
      }
    }
    return saveProfile(_currentUser.copyWith(avatar: ''));
  }

  void registerUser(Profile newUser) {
    _currentUser = newUser;
    _users = [newUser, ..._users.where((u) => u.id != newUser.id)];
    notifyListeners();
  }

  void resetDemo() {
    _currentUser = seedCurrentUser;
    _users = seedProfiles();
    _requests = seedRequests();
    _conversations = seedConversations();
    _blockedIds.clear();
    _blockedUsers = [];
    _needsOnboarding = false;
    notifyListeners();
  }
}
