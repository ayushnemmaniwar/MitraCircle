import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../services/push_service.dart';
import '../theme.dart';
import 'auth_screen.dart';
import 'connections_screen.dart';
import 'discover_screen.dart';
import 'messages_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class HomeShell extends StatefulWidget {
  final AppStore store;

  const HomeShell({required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  String? _openChatUserId;
  bool _wasRequiredOnboarding = false;
  String? _locationPromptedForUserId;
  int _handledAuthSessionGeneration = 0;

  @override
  void initState() {
    super.initState();
    PushService.instance.init(onNotificationTap: _handleNotificationTap);
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final route = data['route']?.toString();
    final participantId = data['participant_id']?.toString();
    if (!mounted) return;
    if (route == 'chat' && participantId != null && participantId.isNotEmpty) {
      _openChat(participantId);
    } else if (route == 'circles') {
      setState(() => _index = 2);
    }
  }

  void _openChat(String participantId) {
    setState(() {
      _index = 3;
      _openChatUserId = participantId;
    });
  }

  void _requestLocationAfterOnboarding(BuildContext context, String userId) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          !context.mounted ||
          !widget.store.isSignedIn ||
          widget.store.currentUser.id != userId) {
        return;
      }

      try {
        await widget.store.setLocationMatchingEnabled(true);
      } catch (e) {
        if (!mounted || !context.mounted) return;
        final message = e.toString().replaceFirst('Bad state: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$message You can change this in Profile.')),
        );
      }
    });
  }

  void _requestLocationOnLogin(BuildContext context, String userId) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          !context.mounted ||
          !widget.store.isSignedIn ||
          widget.store.currentUser.id != userId) {
        return;
      }

      try {
        await widget.store.requestLocationPermissionOnLogin();
      } catch (e) {
        if (!mounted || !context.mounted) return;
        final message = e.toString().replaceFirst('Bad state: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$message You can change this in Profile.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.isSignedIn && !widget.store.isMockDataPreview) {
          _wasRequiredOnboarding = false;
          _locationPromptedForUserId = null;
          return AuthScreen(store: widget.store);
        }

        if (!widget.store.hasLoadedProfile) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: MitraColors.violet),
                  SizedBox(height: 14),
                  Text(
                    'Loading your circle...',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: MitraColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (widget.store.needsOnboarding) {
          _wasRequiredOnboarding = true;
          return OnboardingScreen(
            store: widget.store,
            requiredFirstTime: true,
          );
        }

        if (_wasRequiredOnboarding &&
            !widget.store.locationMatchingEnabled &&
            _locationPromptedForUserId != widget.store.currentUser.id) {
          final userId = widget.store.currentUser.id;
          _handledAuthSessionGeneration = widget.store.authSessionGeneration;
          _locationPromptedForUserId = userId;
          _requestLocationAfterOnboarding(context, userId);
        }
        _wasRequiredOnboarding = false;

        if (widget.store.authSessionGeneration >
            _handledAuthSessionGeneration) {
          _handledAuthSessionGeneration = widget.store.authSessionGeneration;
          final userId = widget.store.currentUser.id;
          if (!widget.store.locationMatchingEnabled &&
              _locationPromptedForUserId != userId) {
            _locationPromptedForUserId = userId;
            _requestLocationOnLogin(context, userId);
          }
        }

        final pendingCount = widget.store.incomingRequestCount;

        final screens = [
          DiscoverScreen(
            store: widget.store,
            onOpenSearch: () => setState(() => _index = 1),
            onOpenChat: _openChat,
          ),
          SearchScreen(
            store: widget.store,
            onOpenChat: _openChat,
          ),
          ConnectionsScreen(
            store: widget.store,
            onOpenChat: _openChat,
            onDiscover: () => setState(() => _index = 0),
          ),
          MessagesScreen(
            store: widget.store,
            initialParticipantId: _openChatUserId,
            onClearedInitial: () {
              if (_openChatUserId != null) {
                setState(() => _openChatUserId = null);
              }
            },
          ),
          ProfileScreen(store: widget.store),
        ];

        return Scaffold(
          body: IndexedStack(index: _index, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.search),
                label: 'Search',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: Icon(Icons.people_outline),
                ),
                selectedIcon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: Icon(Icons.people),
                ),
                label: 'Circles',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: 'Chat',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
