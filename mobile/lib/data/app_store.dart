import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../utils.dart';
import 'mock_data.dart';

/// Unified state store for MitraCircle.
/// Runs immediately in local demo mode when SUPABASE_URL / SUPABASE_ANON_KEY
/// are not supplied; wires live to Supabase Auth + Postgres + RLS + Realtime
/// when configured and signed in.
class AppStore extends ChangeNotifier {
  final bool supabaseEnabled;
  Profile _currentUser = seedCurrentUser;
  List<Profile> _users = seedProfiles();
  List<ConnectionRequest> _requests = seedRequests();
  List<Conversation> _conversations = seedConversations();
  final Set<String> _blockedIds = {};
  RealtimeChannel? _realtimeChannel;
  StreamSubscription<AuthState>? _authSub;
  int _counter = 100;
  bool _syncing = false;

  AppStore({this.supabaseEnabled = false}) {
    if (supabaseEnabled) {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.session != null) {
          refreshFromSupabase();
          _subscribeRealtime();
        } else {
          _realtimeChannel?.unsubscribe();
          _realtimeChannel = null;
          notifyListeners();
        }
      });
      if (isSignedIn) {
        refreshFromSupabase();
        _subscribeRealtime();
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

  bool get isSyncing => _syncing;

  Profile get currentUser => _currentUser;
  List<Profile> get allUsers => List.unmodifiable(_users);
  List<ConnectionRequest> get requests => List.unmodifiable(_requests);
  Set<String> get blockedIds => Set.unmodifiable(_blockedIds);

  List<Profile> get visibleUsers => _users
      .where((u) => canViewerSeeProfile(_currentUser, u, _blockedIds))
      .toList();

  int get sentToday => requestsSentToday(_requests, _currentUser.id);
  int get requestsLeftToday =>
      (dailyRequestLimit - sentToday).clamp(0, dailyRequestLimit);

  int get incomingRequestCount => _requests
      .where((r) =>
          r.status == RequestStatus.pending &&
          r.toId == _currentUser.id &&
          !_blockedIds.contains(r.fromId))
      .length;

  Set<String> get connectedIds => _requests
      .where((r) =>
          r.status == RequestStatus.accepted &&
          (r.fromId == _currentUser.id || r.toId == _currentUser.id))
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

  Future<void> sendEmailOtp(String email) async {
    if (!supabaseEnabled) return;
    await Supabase.instance.client.auth.signInWithOtp(
      email: email.trim().toLowerCase(),
      shouldCreateUser: true,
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
    await _realtimeChannel?.unsubscribe();
    _realtimeChannel = null;
    await Supabase.instance.client.auth.signOut();
    resetDemo();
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
      } else {
        // First-time signed-in user: keep starter profile id synced with auth.uid
        final email = client.auth.currentUser!.email ?? '';
        final verification = detectVerification(email);
        _currentUser = Profile(
          id: uid,
          name: email.split('@').first,
          email: email,
          city: 'Hyderabad',
          locality: 'Kondapur',
          languages: ['English'],
          joinedAt: DateTime.now(),
          verified: verification.verified,
          verifiedBy: verification.verifiedBy,
        );
        _users = [_currentUser, ...fetched];
      }

      final blockRows = await client.from('blocks').select('blocked_id');
      _blockedIds
        ..clear()
        ..addAll((blockRows as List).map((r) => (r as Map)['blocked_id'].toString()));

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
          createdAt: DateTime.parse(r['created_at'] as String),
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
        grouped.putIfAbsent(other, () => []).add(
              ChatMessage(
                id: m['id'].toString(),
                senderId: sender,
                text: (m['body'] as String?) ?? '',
                sentAt: DateTime.parse(m['sent_at'] as String),
              ),
            );
      }
      _conversations = grouped.entries
          .map((e) => Conversation(id: 'c-${e.key}', participantId: e.key, messages: e.value))
          .toList();
    } catch (e) {
      debugPrint('Supabase refresh failed: $e');
    } finally {
      _syncing = false;
      notifyListeners();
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
    if (requestsLeftToday <= 0) {
      return 'Daily limit of $dailyRequestLimit requests reached. Try again tomorrow.';
    }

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
            createdAt: DateTime.parse(row['created_at'] as String),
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

  Future<void> updateRequestStatus(String requestId, RequestStatus status) async {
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

  Future<void> blockUser(String userId) async {
    _blockedIds.add(userId);
    _requests = _requests.map((r) {
      if (r.status == RequestStatus.pending &&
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
      } catch (e) {
        debugPrint('Supabase blockUser failed: $e');
      }
    }
  }

  Future<void> reportUser(String userId, {String reason = 'Safety concern'}) async {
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

  Future<void> saveProfile(Profile updated) async {
    _currentUser = updated;
    _users = _users.map((u) => u.id == updated.id ? updated : u).toList();
    if (!_users.any((u) => u.id == updated.id)) {
      _users = [updated, ..._users];
    }
    notifyListeners();

    if (isSignedIn) {
      try {
        await Supabase.instance.client
            .from('profiles')
            .upsert(updated.toDbJson());
        await refreshFromSupabase();
      } catch (e) {
        debugPrint('Supabase saveProfile failed: $e');
      }
    }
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
    notifyListeners();
  }
}
