import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../utils.dart';
import 'mock_data.dart';

/// Unified state store for MitraCircle.
/// Runs immediately in local demo mode when SUPABASE_URL / SUPABASE_ANON_KEY
/// are not supplied; wires cleanly to Supabase Postgres/RLS when configured.
class AppStore extends ChangeNotifier {
  final bool supabaseEnabled;
  Profile _currentUser = seedCurrentUser;
  List<Profile> _users = seedProfiles();
  List<ConnectionRequest> _requests = seedRequests();
  List<Conversation> _conversations = seedConversations();
  final Set<String> _blockedIds = {};
  int _counter = 100;

  AppStore({this.supabaseEnabled = false});

  Profile get currentUser => _currentUser;
  List<Profile> get allUsers => List.unmodifiable(_users);
  List<ConnectionRequest> get requests => List.unmodifiable(_requests);
  Set<String> get blockedIds => Set.unmodifiable(_blockedIds);

  List<Profile> get visibleUsers => _users
      .where((u) => canViewerSeeProfile(_currentUser, u, _blockedIds))
      .toList();

  int get sentToday => requestsSentToday(_requests, _currentUser.id);
  int get requestsLeftToday => (dailyRequestLimit - sentToday).clamp(0, dailyRequestLimit);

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

  Future<String?> sendRequest(Profile target, String note) async {
    final trimmed = note.trim();
    if (trimmed.length < 8) return 'Add a short intro (at least a few words).';
    if (requestsLeftToday <= 0) {
      return 'Daily limit of $dailyRequestLimit requests reached. Try again tomorrow.';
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

    if (supabaseEnabled) {
      try {
        await Supabase.instance.client.from('connection_requests').insert({
          'from_id': _currentUser.id,
          'to_id': target.id,
          'note': trimmed,
        });
      } catch (e) {
        debugPrint('Supabase sendRequest sync failed: $e');
      }
    }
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
      if (!_conversations.any((c) => c.participantId == otherId)) {
        _conversations = [
          ..._conversations,
          Conversation(id: 'c-$otherId', participantId: otherId, messages: []),
        ];
      }
    }
    notifyListeners();

    if (supabaseEnabled) {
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

    if (supabaseEnabled) {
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

    if (supabaseEnabled) {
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
    if (supabaseEnabled) {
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

  void saveProfile(Profile updated) {
    _currentUser = updated;
    _users = _users.map((u) => u.id == updated.id ? updated : u).toList();
    if (!_users.any((u) => u.id == updated.id)) {
      _users = [updated, ..._users];
    }
    notifyListeners();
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
