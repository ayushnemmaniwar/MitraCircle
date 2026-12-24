import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../data/app_store.dart';
import '../data/mock_data.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets/common.dart';

/// Palette harmonizing with the locked C2 M-orbit app icon (#211D3A).
class _OrbitPalette {
  static const spaceDeep = Color(0xFF120F26);
  static const spaceMid = Color(0xFF1D183B);
  static const spaceGlow = Color(0xFF2D2558);
  static const violet = Color(0xFF8C7BFF);
  static const violetDeep = Color(0xFF5E4CE6);
  static const mint = Color(0xFF4CE6B4);
  static const amber = Color(0xFFFFD07A);
  static const paper = Color(0xFFFBF7EE);
  static const paperInk = Color(0xFF201E2E);
  static const paperMuted = Color(0xFF6B6779);
  static const paperRule = Color(0xFFCFC8B8);
  static const paperMint = Color(0xFF1A8763);
  static const textSoft = Color(0xFFC9C4DF);
}

enum OrbitRing { inner, middle, outer }

extension OrbitRingX on OrbitRing {
  String get label => switch (this) {
    OrbitRing.inner => 'INNER · SAME ROOTS',
    OrbitRing.middle => 'MID · SHARED WORLD',
    OrbitRing.outer => 'OUTER · SHARED VIBE',
  };

  Color get color => switch (this) {
    OrbitRing.inner => _OrbitPalette.mint,
    OrbitRing.middle => _OrbitPalette.violet,
    OrbitRing.outer => _OrbitPalette.amber,
  };
}

class OverlapItem {
  final String category;
  final String value;
  final String shortLabel;

  const OverlapItem({
    required this.category,
    required this.value,
    required this.shortLabel,
  });
}

class OrbitMatch {
  final Profile profile;
  final OrbitRing ring;
  final List<OverlapItem> overlaps;
  final int score;

  const OrbitMatch({
    required this.profile,
    required this.ring,
    required this.overlaps,
    required this.score,
  });
}

/// Computes privacy-safe shared traits between two profiles (never exact km).
OrbitMatch computeOrbitMatch(Profile viewer, Profile other) {
  final items = <OverlapItem>[];

  if (viewer.college.isNotEmpty && viewer.college == other.college) {
    items.add(
      OverlapItem(
        category: 'SAME COLLEGE',
        value: other.college,
        shortLabel: other.college,
      ),
    );
  }
  if (viewer.school.isNotEmpty && viewer.school == other.school) {
    items.add(
      OverlapItem(
        category: 'SAME SCHOOL',
        value: other.school,
        shortLabel: other.school,
      ),
    );
  }
  if (viewer.hometown.isNotEmpty && viewer.hometown == other.hometown) {
    items.add(
      OverlapItem(
        category: 'SAME HOMETOWN',
        value: other.hometown,
        shortLabel: other.hometown,
      ),
    );
  }
  if (viewer.company.isNotEmpty &&
      !other.hideCompanyUntilConnected &&
      viewer.company == other.company) {
    items.add(
      OverlapItem(
        category: 'SAME COMPANY',
        value: other.company,
        shortLabel: other.company,
      ),
    );
  }
  if (viewer.city.isNotEmpty &&
      viewer.city == other.city &&
      viewer.locality.isNotEmpty &&
      viewer.locality == other.locality) {
    items.add(
      OverlapItem(
        category: 'SAME AREA',
        value: other.locality,
        shortLabel: other.locality,
      ),
    );
  }
  for (final lang in viewer.languages.where(other.languages.contains).take(2)) {
    items.add(
      OverlapItem(category: 'LANGUAGE', value: lang, shortLabel: lang),
    );
  }
  for (final interest
      in viewer.interests.where(other.interests.contains).take(3)) {
    items.add(
      OverlapItem(
        category: 'INTEREST',
        value: interest,
        shortLabel: interest,
      ),
    );
  }

  final hasStrongRoot =
      (viewer.college.isNotEmpty && viewer.college == other.college) ||
      (viewer.school.isNotEmpty && viewer.school == other.school) ||
      (viewer.hometown.isNotEmpty && viewer.hometown == other.hometown);
  final hasMidTie =
      (viewer.company.isNotEmpty &&
          !other.hideCompanyUntilConnected &&
          viewer.company == other.company) ||
      (viewer.city.isNotEmpty &&
          viewer.city == other.city &&
          viewer.locality.isNotEmpty &&
          viewer.locality == other.locality);

  final score = matchingScore(viewer, other);
  final OrbitRing ring;
  if (score >= 3 || (hasStrongRoot && items.length >= 2)) {
    ring = OrbitRing.inner;
  } else if (score == 2 || hasStrongRoot || hasMidTie) {
    ring = OrbitRing.middle;
  } else {
    ring = OrbitRing.outer;
  }

  return OrbitMatch(
    profile: other,
    ring: ring,
    overlaps: items,
    score: score,
  );
}

class OrbitPrototypeScreen extends StatefulWidget {
  final AppStore store;
  final void Function(String participantId) onOpenChat;

  /// Allows tests to disable real accelerometer subscription if desired.
  final bool enableShakeSensor;

  const OrbitPrototypeScreen({
    super.key,
    required this.store,
    required this.onOpenChat,
    this.enableShakeSensor = true,
  });

  @override
  State<OrbitPrototypeScreen> createState() => _OrbitPrototypeScreenState();
}

class _OrbitPrototypeScreenState extends State<OrbitPrototypeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _vennController;
  late final AnimationController _receiptController;
  late final AnimationController _buttonBounceController;

  StreamSubscription<UserAccelerometerEvent>? _accelSub;
  DateTime _lastShakeAt = DateTime.fromMillisecondsSinceEpoch(0);
  final math.Random _rng = math.Random();

  bool _useDemoCrowd = false;
  OrbitMatch? _selectedVenn;
  OrbitMatch? _activeReceipt;
  int _receiptNumber = 41;
  String? _lastReceiptProfileId;
  bool _isDraggingPeer = false;
  Offset? _dragPosition;
  Profile? _draggingProfile;
  bool _hubHovered = false;

  static const _receiptSignOffs = [
    'Good vibes · Zero awkwardness',
    'Chai recommended · Same city, smaller world',
    'Verified spark · Say hi like a normal human',
    'No swiping left · Just shared roots',
  ];

  @override
  void initState() {
    super.initState();
    _useDemoCrowd = widget.store.visibleUsers.length < 4;

    _orbitController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 36),
    )..repeat();

    _vennController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 520),
    );

    _receiptController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 620),
    );

    _buttonBounceController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 260),
    );

    if (widget.enableShakeSensor) {
      _startShakeListener();
    }
  }

  void _startShakeListener() {
    try {
      _accelSub = userAccelerometerEventStream().listen(
        (event) {
          if (!mounted) return;
          final mag = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          if (mag > 16.5) {
            final now = DateTime.now();
            if (now.difference(_lastShakeAt).inMilliseconds > 1400) {
              _lastShakeAt = now;
              _triggerReceiptDrop();
            }
          }
        },
        onError: (_) {
          // Device or platform has no accelerometer; button still works.
        },
      );
    } catch (_) {
      // Gracefully ignore platforms where sensor plugin is unavailable.
    }
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _orbitController.dispose();
    _vennController.dispose();
    _receiptController.dispose();
    _buttonBounceController.dispose();
    super.dispose();
  }

  Profile get _viewer =>
      _useDemoCrowd ? seedCurrentUser : widget.store.currentUser;

  List<OrbitMatch> get _matches {
    final viewer = _viewer;
    final peers = _useDemoCrowd
        ? seedProfiles().where((p) => p.id != seedCurrentUser.id).toList()
        : widget.store.visibleUsers;

    final matches = peers.map((p) => computeOrbitMatch(viewer, p)).toList()
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return b.overlaps.length.compareTo(a.overlaps.length);
      });
    return matches.take(10).toList();
  }

  void _openVenn(OrbitMatch match) {
    HapticFeedback.mediumImpact();
    setState(() {
      _activeReceipt = null;
      _selectedVenn = match;
      _isDraggingPeer = false;
      _dragPosition = null;
      _draggingProfile = null;
      _hubHovered = false;
    });
    _vennController.forward(from: 0);
  }

  Future<void> _closeVenn() async {
    await _vennController.reverse();
    if (mounted) {
      setState(() => _selectedVenn = null);
    }
  }

  Future<void> _triggerReceiptDrop() async {
    final all = _matches;
    if (all.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No peers in orbit yet — switch to Demo!')),
        );
      }
      return;
    }

    // Prefer someone sharing at least 1 trait, and different from last ticket.
    var pool = all.where((m) => m.overlaps.isNotEmpty).toList();
    if (pool.isEmpty) pool = all;
    if (pool.length > 1 && _lastReceiptProfileId != null) {
      pool = pool
          .where((m) => m.profile.id != _lastReceiptProfileId)
          .toList();
    }
    final picked = pool[_rng.nextInt(pool.length)];

    _buttonBounceController.forward(from: 0);
    unawaited(HapticFeedback.heavyImpact());
    Future.delayed(
      Duration(milliseconds: 90),
      () => HapticFeedback.lightImpact(),
    );
    Future.delayed(
      Duration(milliseconds: 180),
      () => HapticFeedback.selectionClick(),
    );

    setState(() {
      _selectedVenn = null;
      _receiptNumber++;
      _lastReceiptProfileId = picked.profile.id;
      _activeReceipt = picked;
    });
    _receiptController.forward(from: 0);
  }

  Future<void> _closeReceipt() async {
    await _receiptController.reverse();
    if (mounted) {
      setState(() => _activeReceipt = null);
    }
  }

  Future<void> _handleSayHi(Profile target) async {
    if (_useDemoCrowd && !widget.store.isMockDataPreview) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Demo bubble — tap "Live" above to connect with real peers.',
          ),
        ),
      );
      return;
    }

    final connected = widget.store.isConnectedTo(target.id);
    if (connected) {
      widget.store.ensureConversation(target.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOpenChat(target.id);
      return;
    }

    final pending = widget.store.pendingRequestWith(target.id);
    if (pending != null && pending.toId == widget.store.currentUser.id) {
      await widget.store.updateRequestStatus(
        pending.id,
        RequestStatus.accepted,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected with ${target.name}!')),
        );
      }
      return;
    }
    if (pending != null) return;

    await showIntroRequestSheet(context, store: widget.store, target: target);
    if (mounted) setState(() {});
  }

  String _sayHiLabel(Profile target) {
    if (_useDemoCrowd && !widget.store.isMockDataPreview) {
      return 'Say hi (demo)';
    }
    if (widget.store.isConnectedTo(target.id)) return 'Message';
    final pending = widget.store.pendingRequestWith(target.id);
    if (pending != null) {
      return pending.fromId == widget.store.currentUser.id
          ? 'Requested'
          : 'Accept';
    }
    return 'Say hi';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _OrbitPalette.spaceDeep,
        body: AnimatedBuilder(
          animation: widget.store,
          builder: (context, _) {
            final matches = _matches;
            final viewer = _viewer;
            return Stack(
              children: [
                // Deep midnight-indigo cosmic canvas.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -0.06),
                        radius: 1.05,
                        colors: [
                          _OrbitPalette.spaceGlow,
                          _OrbitPalette.spaceMid,
                          _OrbitPalette.spaceDeep,
                        ],
                      ),
                    ),
                  ),
                ),

                // Subtle starfield dust.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _StarfieldPainter()),
                  ),
                ),

                // Main interactive layout.
                SafeArea(
                  child: Column(
                    children: [
                      _buildTopBar(),
                      _buildSubtitleHint(),
                      Expanded(
                        child: _OrbitStage(
                          viewer: viewer,
                          matches: matches,
                          orbitAnimation: _orbitController,
                          isDraggingPeer: _isDraggingPeer,
                          hubHovered: _hubHovered,
                          dragPosition: _dragPosition,
                          draggingProfile: _draggingProfile,
                          onDragStart: (profile, pos) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _isDraggingPeer = true;
                              _draggingProfile = profile;
                              _dragPosition = pos;
                            });
                          },
                          onDragUpdate: (pos, overHub) {
                            setState(() {
                              _dragPosition = pos;
                              _hubHovered = overHub;
                            });
                          },
                          onDragEnd: (match, droppedOnHub) {
                            if (droppedOnHub) {
                              _openVenn(match);
                            } else {
                              setState(() {
                                _isDraggingPeer = false;
                                _draggingProfile = null;
                                _dragPosition = null;
                                _hubHovered = false;
                              });
                            }
                          },
                          onTapPeer: _openVenn,
                        ),
                      ),
                      _buildBottomControls(matches.isNotEmpty),
                    ],
                  ),
                ),

                // Live Venn overlap overlay.
                if (_selectedVenn != null)
                  Positioned.fill(
                    child: _VennOverlay(
                      viewer: viewer,
                      match: _selectedVenn!,
                      animation: _vennController,
                      sayHiLabel: _sayHiLabel(_selectedVenn!.profile),
                      sayHiEnabled:
                          _sayHiLabel(_selectedVenn!.profile) != 'Requested',
                      isDemo: _useDemoCrowd && !widget.store.isMockDataPreview,
                      onClose: _closeVenn,
                      onSayHi: () => _handleSayHi(_selectedVenn!.profile),
                    ),
                  ),

                // Thermal receipt drop overlay.
                if (_activeReceipt != null)
                  Positioned.fill(
                    child: _ReceiptDropOverlay(
                      match: _activeReceipt!,
                      receiptNumber: _receiptNumber,
                      signOff:
                          _receiptSignOffs[_receiptNumber %
                              _receiptSignOffs.length],
                      animation: _receiptController,
                      sayHiLabel: _sayHiLabel(_activeReceipt!.profile),
                      sayHiEnabled:
                          _sayHiLabel(_activeReceipt!.profile) != 'Requested',
                      isDemo: _useDemoCrowd && !widget.store.isMockDataPreview,
                      onClose: _closeReceipt,
                      onPrintAnother: _triggerReceiptDrop,
                      onSayHi: () => _handleSayHi(_activeReceipt!.profile),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 6, 14, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back_rounded, color: Colors.white),
            tooltip: 'Back to Classic',
          ),
          SizedBox(width: 2),
          Text(
            'Orbit',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(width: 7),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: _OrbitPalette.mint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: _OrbitPalette.mint.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              'LAB',
              style: TextStyle(
                color: _OrbitPalette.mint,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          Spacer(),
          _CrowdModeToggle(
            useDemo: _useDemoCrowd,
            liveCount: widget.store.visibleUsers.length,
            onChanged: (demo) {
              HapticFeedback.selectionClick();
              setState(() {
                _useDemoCrowd = demo;
                _selectedVenn = null;
                _activeReceipt = null;
                _lastReceiptProfileId = null;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitleHint() {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, 4),
      child: Column(
        children: [
          Text(
            _isDraggingPeer
                ? (_hubHovered
                      ? 'Release to reveal what you share!'
                      : 'Pull them into your circle')
                : 'Tap or drag a bubble onto you · Rings = shared world, never km',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _hubHovered ? _OrbitPalette.mint : _OrbitPalette.textSoft,
            ),
          ),
          SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(color: _OrbitPalette.mint, label: 'Roots'),
              SizedBox(width: 12),
              _LegendDot(color: _OrbitPalette.violet, label: 'World'),
              SizedBox(width: 12),
              _LegendDot(color: _OrbitPalette.amber, label: 'Vibe'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(bool hasPeers) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Shake your phone or press below',
            style: TextStyle(
              fontSize: 11,
              color: _OrbitPalette.textSoft.withValues(alpha: 0.78),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 9),
          ScaleTransition(
            scale: Tween<double>(begin: 1.0, end: 0.94)
                .chain(CurveTween(curve: Curves.elasticOut))
                .animate(_buttonBounceController),
            child: Material(
              color: _OrbitPalette.paper,
              borderRadius: BorderRadius.circular(999),
              elevation: 8,
              shadowColor: Colors.black.withValues(alpha: 0.45),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: hasPeers ? _triggerReceiptDrop : null,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 19,
                        color: _OrbitPalette.paperInk,
                      ),
                      SizedBox(width: 9),
                      Text(
                        'Shake for 1 match',
                        style: TextStyle(
                          color: _OrbitPalette.paperInk,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrowdModeToggle extends StatelessWidget {
  final bool useDemo;
  final int liveCount;
  final ValueChanged<bool> onChanged;

  const _CrowdModeToggle({
    required this.useDemo,
    required this.liveCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill('Demo', selected: useDemo, onTap: () => onChanged(true)),
          _pill(
            'Live ($liveCount)',
            selected: !useDemo,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }

  Widget _pill(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? _OrbitPalette.violet : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : _OrbitPalette.textSoft,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 6),
            ],
          ),
        ),
        SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: _OrbitPalette.textSoft.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _OrbitStage extends StatefulWidget {
  final Profile viewer;
  final List<OrbitMatch> matches;
  final Animation<double> orbitAnimation;
  final bool isDraggingPeer;
  final bool hubHovered;
  final Offset? dragPosition;
  final Profile? draggingProfile;
  final void Function(Profile profile, Offset localPos) onDragStart;
  final void Function(Offset localPos, bool overHub) onDragUpdate;
  final void Function(OrbitMatch match, bool droppedOnHub) onDragEnd;
  final ValueChanged<OrbitMatch> onTapPeer;

  const _OrbitStage({
    required this.viewer,
    required this.matches,
    required this.orbitAnimation,
    required this.isDraggingPeer,
    required this.hubHovered,
    required this.dragPosition,
    required this.draggingProfile,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onTapPeer,
  });

  @override
  State<_OrbitStage> createState() => _OrbitStageState();
}

class _OrbitStageState extends State<_OrbitStage> {
  final Map<String, Offset> _manualOffsets = {};

  @override
  void didUpdateWidget(covariant _OrbitStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isDraggingPeer && oldWidget.isDraggingPeer) {
      _manualOffsets.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final center = Offset(w / 2, h / 2);
        final maxR = math.min(w, h) * 0.44;
        final ringRadii = <OrbitRing, double>{
          OrbitRing.inner: maxR * 0.50,
          OrbitRing.middle: maxR * 0.78,
          OrbitRing.outer: maxR * 1.03,
        };
        const hubRadius = 40.0;
        const captureRadius = 86.0;

        // Partition matches by ring so each ring spreads peers evenly.
        final grouped = <OrbitRing, List<OrbitMatch>>{
          OrbitRing.inner: [],
          OrbitRing.middle: [],
          OrbitRing.outer: [],
        };
        for (final m in widget.matches) {
          grouped[m.ring]!.add(m);
        }

        return AnimatedBuilder(
          animation: widget.orbitAnimation,
          builder: (context, _) {
            final t = widget.orbitAnimation.value;

            final peerPositions = <String, Offset>{};
            for (final ring in OrbitRing.values) {
              final list = grouped[ring]!;
              final r = ringRadii[ring]!;
              final dir = ring == OrbitRing.middle ? -1.0 : 1.0;
              final baseOffset = switch (ring) {
                OrbitRing.inner => -math.pi / 2,
                OrbitRing.middle => -math.pi / 6,
                OrbitRing.outer => math.pi / 5,
              };
              final speed = switch (ring) {
                OrbitRing.inner => 1.0,
                OrbitRing.middle => 0.75,
                OrbitRing.outer => 0.55,
              };
              for (var i = 0; i < list.length; i++) {
                final m = list[i];
                final baseAngle =
                    baseOffset +
                    (2 * math.pi * i / list.length) +
                    (t * 2 * math.pi * speed * dir);
                final bob = math.sin(t * 2 * math.pi * 4 + i * 1.9) * 3.5;
                final resting = Offset(
                  center.dx + math.cos(baseAngle) * r,
                  center.dy + math.sin(baseAngle) * (r * 1.06) + bob,
                );
                peerPositions[m.profile.id] =
                    _manualOffsets[m.profile.id] ?? resting;
              }
            }

            final activeDragPos = widget.dragPosition;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Concentric rings + magnetic tether.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _OrbitRingsPainter(
                        center: center,
                        ringRadii: ringRadii,
                        pulse: t,
                        hubHovered: widget.hubHovered,
                        isDragging: widget.isDraggingPeer,
                        dragPosition: activeDragPos,
                      ),
                    ),
                  ),
                ),

                // Empty live-mode note if no peers exist yet.
                if (widget.matches.isEmpty)
                  Positioned(
                    top: center.dy + hubRadius + 30,
                    left: 36,
                    right: 36,
                    child: Text(
                      'No live peers visible right now.\nTap "Demo" above to feel the orbit!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _OrbitPalette.textSoft,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),

                // Central "YOU" magnetic hub.
                Positioned(
                  left: center.dx - hubRadius - 12,
                  top: center.dy - hubRadius - 12,
                  width: (hubRadius + 12) * 2,
                  height: (hubRadius + 12) * 2,
                  child: Center(
                    child: AnimatedScale(
                      duration: Duration(milliseconds: 180),
                      curve: Curves.easeOutBack,
                      scale: widget.hubHovered
                          ? 1.22
                          : (widget.isDraggingPeer ? 1.08 : 1.0),
                      child: Container(
                        width: hubRadius * 2,
                        height: hubRadius * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _OrbitPalette.violet.withValues(alpha: 0.45),
                              _OrbitPalette.spaceMid,
                            ],
                          ),
                          border: Border.all(
                            color: widget.hubHovered
                                ? _OrbitPalette.mint
                                : _OrbitPalette.violet,
                            width: widget.hubHovered ? 3 : 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (widget.hubHovered
                                          ? _OrbitPalette.mint
                                          : _OrbitPalette.violet)
                                      .withValues(alpha: 0.55),
                              blurRadius: widget.hubHovered ? 28 : 20,
                              spreadRadius: widget.hubHovered ? 4 : 1,
                            ),
                          ],
                        ),
                        padding: EdgeInsets.all(3),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Center(
                              child: MitraAvatar(
                                profile: widget.viewer,
                                size: hubRadius * 2 - 10,
                              ),
                            ),
                            Positioned(
                              bottom: -8,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.hubHovered
                                        ? _OrbitPalette.mint
                                        : _OrbitPalette.violet,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'YOU',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                      color: widget.hubHovered
                                          ? _OrbitPalette.spaceDeep
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Orbiting draggable/tappable peer bubbles.
                for (final match in widget.matches)
                  _buildPeerBubble(
                    match: match,
                    pos: peerPositions[match.profile.id]!,
                    center: center,
                    captureRadius: captureRadius,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPeerBubble({
    required OrbitMatch match,
    required Offset pos,
    required Offset center,
    required double captureRadius,
  }) {
    final p = match.profile;
    final isBeingDragged = widget.draggingProfile?.id == p.id;
    final diameter = match.ring == OrbitRing.inner
        ? 56.0
        : (match.ring == OrbitRing.middle ? 50.0 : 44.0);
    final firstName = p.name.split(' ').first;

    return Positioned(
      left: pos.dx - diameter / 2 - 14,
      top: pos.dy - diameter / 2 - 4,
      width: diameter + 28,
      child: GestureDetector(
        onTap: () => widget.onTapPeer(match),
        onPanStart: (_) {
          setState(() => _manualOffsets[p.id] = pos);
          widget.onDragStart(p, pos);
        },
        onPanUpdate: (details) {
          final next = (_manualOffsets[p.id] ?? pos) + details.delta;
          setState(() => _manualOffsets[p.id] = next);
          final overHub = (next - center).distance <= captureRadius;
          widget.onDragUpdate(next, overHub);
        },
        onPanEnd: (_) {
          final finalPos = _manualOffsets[p.id] ?? pos;
          final droppedOnHub = (finalPos - center).distance <= captureRadius;
          widget.onDragEnd(match, droppedOnHub);
        },
        onPanCancel: () {
          widget.onDragEnd(match, false);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              duration: Duration(milliseconds: 140),
              scale: isBeingDragged ? 1.16 : 1.0,
              child: Container(
                width: diameter,
                height: diameter,
                padding: EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _OrbitPalette.spaceMid,
                  border: Border.all(
                    color: match.ring.color.withValues(
                      alpha: isBeingDragged ? 1.0 : 0.82,
                    ),
                    width: isBeingDragged ? 2.8 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: match.ring.color.withValues(
                        alpha: isBeingDragged ? 0.55 : 0.25,
                      ),
                      blurRadius: isBeingDragged ? 18 : 10,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Center(
                      child: MitraAvatar(profile: p, size: diameter - 8),
                    ),
                    if (match.overlaps.isNotEmpty)
                      Positioned(
                        top: -5,
                        right: -5,
                        child: Container(
                          constraints: BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: match.ring.color,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _OrbitPalette.spaceDeep,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${match.overlaps.length}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: _OrbitPalette.spaceDeep,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 3),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: _OrbitPalette.spaceDeep.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 64; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = rng.nextDouble() * 1.4 + 0.4;
      final alpha = rng.nextDouble() * 0.25 + 0.06;
      paint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrbitRingsPainter extends CustomPainter {
  final Offset center;
  final Map<OrbitRing, double> ringRadii;
  final double pulse;
  final bool hubHovered;
  final bool isDragging;
  final Offset? dragPosition;

  const _OrbitRingsPainter({
    required this.center,
    required this.ringRadii,
    required this.pulse,
    required this.hubHovered,
    required this.isDragging,
    required this.dragPosition,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final breathe = math.sin(pulse * 2 * math.pi * 3) * 0.04;

    for (final ring in OrbitRing.values) {
      final r = ringRadii[ring]!;
      final oval = Rect.fromCenter(center: center, width: r * 2, height: r * 2.12);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = ring.color.withValues(alpha: 0.22 + breathe);
      canvas.drawOval(oval, paint);
    }

    // Center magnetic capture halo when dragging.
    if (isDragging) {
      final haloPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hubHovered ? 2.4 : 1.4
        ..color = (hubHovered ? _OrbitPalette.mint : _OrbitPalette.violet)
            .withValues(alpha: hubHovered ? 0.85 : 0.45);
      canvas.drawCircle(center, hubHovered ? 88 : 74, haloPaint);

      if (dragPosition != null) {
        final tether = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hubHovered ? 2.5 : 1.6
          ..color = (hubHovered ? _OrbitPalette.mint : _OrbitPalette.violet)
              .withValues(alpha: hubHovered ? 0.9 : 0.55);
        canvas.drawLine(center, dragPosition!, tether);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitRingsPainter old) =>
      old.pulse != pulse ||
      old.hubHovered != hubHovered ||
      old.isDragging != isDragging ||
      old.dragPosition != dragPosition;
}

class _VennOverlay extends StatelessWidget {
  final Profile viewer;
  final OrbitMatch match;
  final Animation<double> animation;
  final String sayHiLabel;
  final bool sayHiEnabled;
  final bool isDemo;
  final VoidCallback onClose;
  final VoidCallback onSayHi;

  const _VennOverlay({
    required this.viewer,
    required this.match,
    required this.animation,
    required this.sayHiLabel,
    required this.sayHiEnabled,
    required this.isDemo,
    required this.onClose,
    required this.onSayHi,
  });

  @override
  Widget build(BuildContext context) {
    final peer = match.profile;
    final firstName = peer.name.split(' ').first;
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    final merge = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);

    return GestureDetector(
      onTap: onClose,
      child: FadeTransition(
        opacity: fade,
        child: Container(
          color: _OrbitPalette.spaceDeep.withValues(alpha: 0.78),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: () {},
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 22, 20, 20),
                    decoration: BoxDecoration(
                      color: Color(0xFF211C42),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 36,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: match.ring.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            match.ring.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: match.ring.color,
                            ),
                          ),
                        ),
                        SizedBox(height: 16),
                        // Animated live Venn circles.
                        AnimatedBuilder(
                          animation: merge,
                          builder: (context, _) {
                            final t = merge.value.clamp(0.0, 1.2);
                            return SizedBox(
                              height: 166,
                              width: 290,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CustomPaint(
                                    size: Size(290, 166),
                                    painter: _VennDiagramPainter(progress: t),
                                  ),
                                  Positioned(
                                    left: 24 + (1 - t.clamp(0.0, 1.0)) * -18,
                                    child: _vennAvatar(
                                      viewer,
                                      'YOU',
                                      _OrbitPalette.violet,
                                    ),
                                  ),
                                  Positioned(
                                    right: 24 + (1 - t.clamp(0.0, 1.0)) * -18,
                                    child: _vennAvatar(
                                      peer,
                                      firstName.toUpperCase(),
                                      _OrbitPalette.mint,
                                    ),
                                  ),
                                  Opacity(
                                    opacity: ((t - 0.35) / 0.65).clamp(
                                      0.0,
                                      1.0,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${match.overlaps.length}',
                                          style: TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            height: 1.0,
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          match.overlaps.length == 1
                                              ? 'IN COMMON'
                                              : 'SHARED',
                                          style: TextStyle(
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.0,
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                peer.age != null
                                    ? '${peer.name}, ${peer.age}'
                                    : peer.name,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (peer.verified) ...[
                              SizedBox(width: 6),
                              Icon(
                                Icons.verified_rounded,
                                size: 17,
                                color: _OrbitPalette.mint,
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          [
                            if (peer.locality.isNotEmpty) peer.locality,
                            if (peer.city.isNotEmpty) peer.city,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _OrbitPalette.textSoft,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (peer.bio.isNotEmpty) ...[
                          SizedBox(height: 10),
                          Text(
                            peer.bio,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                        SizedBox(height: 14),
                        if (match.overlaps.isNotEmpty)
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 7,
                            runSpacing: 7,
                            children: match.overlaps
                                .map(
                                  (o) => Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _OrbitPalette.mint.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: _OrbitPalette.mint.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      o.shortLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: _OrbitPalette.mint,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          )
                        else
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _OrbitPalette.amber.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Wildcard in ${peer.city} — totally fresh perspective',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _OrbitPalette.amber,
                              ),
                            ),
                          ),
                        SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _OrbitPalette.textSoft,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  padding: EdgeInsets.symmetric(vertical: 13),
                                ),
                                onPressed: onClose,
                                child: Text('Back to orbit'),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _OrbitPalette.mint,
                                  foregroundColor: _OrbitPalette.spaceDeep,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  padding: EdgeInsets.symmetric(vertical: 13),
                                ),
                                onPressed: sayHiEnabled ? onSayHi : null,
                                icon: Icon(
                                  Icons.waving_hand_rounded,
                                  size: 16,
                                ),
                                label: Text(sayHiLabel),
                              ),
                            ),
                          ],
                        ),
                        if (isDemo) ...[
                          SizedBox(height: 9),
                          Text(
                            'Preview profile · No real requests sent in Demo mode',
                            style: TextStyle(
                              fontSize: 10,
                              color: _OrbitPalette.textSoft.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _vennAvatar(Profile profile, String tag, Color accent) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: accent, width: 2),
          ),
          child: MitraAvatar(profile: profile, size: 46),
        ),
        SizedBox(height: 4),
        Text(
          tag,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: accent,
          ),
        ),
      ],
    );
  }
}

class _VennDiagramPainter extends CustomPainter {
  final double progress;

  const _VennDiagramPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.15);
    final cy = size.height / 2;
    final r = 74.0;
    final separation = 96.0 - (48.0 * p.clamp(0.0, 1.0));
    final leftCenter = Offset(size.width / 2 - separation, cy);
    final rightCenter = Offset(size.width / 2 + separation, cy);

    final leftPath = Path()
      ..addOval(Rect.fromCircle(center: leftCenter, radius: r));
    final rightPath = Path()
      ..addOval(Rect.fromCircle(center: rightCenter, radius: r));

    canvas.drawPath(
      leftPath,
      Paint()..color = _OrbitPalette.violetDeep.withValues(alpha: 0.36),
    );
    canvas.drawPath(
      rightPath,
      Paint()..color = _OrbitPalette.mint.withValues(alpha: 0.28),
    );

    final overlap = Path.combine(PathOperation.intersect, leftPath, rightPath);
    canvas.drawPath(
      overlap,
      Paint()
        ..shader = LinearGradient(
          colors: [_OrbitPalette.violet, _OrbitPalette.mint],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(
      leftPath,
      stroke..color = _OrbitPalette.violet.withValues(alpha: 0.85),
    );
    canvas.drawPath(
      rightPath,
      stroke..color = _OrbitPalette.mint.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _VennDiagramPainter old) =>
      old.progress != progress;
}

class _ReceiptDropOverlay extends StatelessWidget {
  final OrbitMatch match;
  final int receiptNumber;
  final String signOff;
  final Animation<double> animation;
  final String sayHiLabel;
  final bool sayHiEnabled;
  final bool isDemo;
  final VoidCallback onClose;
  final VoidCallback onPrintAnother;
  final VoidCallback onSayHi;

  const _ReceiptDropOverlay({
    required this.match,
    required this.receiptNumber,
    required this.signOff,
    required this.animation,
    required this.sayHiLabel,
    required this.sayHiEnabled,
    required this.isDemo,
    required this.onClose,
    required this.onPrintAnother,
    required this.onSayHi,
  });

  @override
  Widget build(BuildContext context) {
    final peer = match.profile;
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    final slide = Tween<Offset>(
      begin: Offset(0, -1.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack));
    final tilt = Tween<double>(
      begin: -0.06,
      end: -0.015,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    final now = DateTime.now();
    final timeStr = shortTime(now);
    final ticketNo = '#${receiptNumber.toString().padLeft(4, '0')}';

    return GestureDetector(
      onTap: onClose,
      child: FadeTransition(
        opacity: fade,
        child: Container(
          color: _OrbitPalette.spaceDeep.withValues(alpha: 0.72),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 14, 24, 24),
              child: Column(
                children: [
                  // Printer lip slot.
                  Container(
                    width: double.infinity,
                    height: 14,
                    margin: EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: Color(0xFF0A0817),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  // Sliding thermal receipt paper.
                  SlideTransition(
                    position: slide,
                    child: AnimatedBuilder(
                      animation: tilt,
                      builder: (context, child) => Transform.rotate(
                        angle: tilt.value,
                        alignment: Alignment.topCenter,
                        child: child,
                      ),
                      child: GestureDetector(
                        onTap: () {},
                        child: Container(
                          width: double.infinity,
                          margin: EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.48),
                                blurRadius: 28,
                                offset: Offset(0, 18),
                              ),
                            ],
                          ),
                          child: ClipPath(
                            clipper: _SawtoothReceiptClipper(),
                            child: Container(
                              color: _OrbitPalette.paper,
                              padding: EdgeInsets.fromLTRB(20, 18, 20, 30),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'MITRACIRCLE',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 3.0,
                                      color: _OrbitPalette.paperInk,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'SERENDIPITY RECEIPT · $ticketNo · $timeStr',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: _OrbitPalette.paperMuted,
                                    ),
                                  ),
                                  SizedBox(height: 10),
                                  _DashedDivider(),
                                  SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: _OrbitPalette.paperInk,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: MitraAvatar(
                                          profile: peer,
                                          size: 54,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              peer.age != null
                                                  ? '${peer.name}, ${peer.age}'
                                                  : peer.name,
                                              style: TextStyle(
                                                fontSize: 16.5,
                                                fontWeight: FontWeight.w800,
                                                color: _OrbitPalette.paperInk,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              [
                                                if (peer.locality.isNotEmpty)
                                                  peer.locality.toUpperCase(),
                                                if (peer.city.isNotEmpty)
                                                  peer.city.toUpperCase(),
                                              ].join(' · '),
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: _OrbitPalette.paperMuted,
                                              ),
                                            ),
                                            if (peer.verified) ...[
                                              SizedBox(height: 5),
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color:
                                                        _OrbitPalette.paperMint,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  '✓ VERIFIED',
                                                  style: TextStyle(
                                                    fontFamily: 'monospace',
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.7,
                                                    color:
                                                        _OrbitPalette.paperMint,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 12),
                                  _DashedDivider(),
                                  SizedBox(height: 10),
                                  if (match.overlaps.isNotEmpty)
                                    ...match.overlaps.map(
                                      (o) => _ReceiptRow(
                                        left: o.category,
                                        right: o.value,
                                      ),
                                    )
                                  else
                                    _ReceiptRow(
                                      left: 'WILDCARD',
                                      right: 'Same city energy',
                                    ),
                                  SizedBox(height: 6),
                                  _DashedDivider(),
                                  SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'OVERLAP SCORE',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          color: _OrbitPalette.paperInk,
                                        ),
                                      ),
                                      Text(
                                        '${match.score} / 6 TRAITS',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: _OrbitPalette.paperInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (peer.bio.isNotEmpty) ...[
                                    SizedBox(height: 10),
                                    Text(
                                      '"${peer.bio}"',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontStyle: FontStyle.italic,
                                        color: _OrbitPalette.paperMuted,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: 14),
                                  SizedBox(
                                    height: 30,
                                    child: CustomPaint(
                                      painter: _BarcodePainter(
                                        seed: receiptNumber * 17 + peer.id.hashCode,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    signOff.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      color: _OrbitPalette.paperMuted,
                                    ),
                                  ),
                                  SizedBox(height: 14),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _OrbitPalette.paperInk,
                                      foregroundColor: _OrbitPalette.paper,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                    ),
                                    onPressed: sayHiEnabled ? onSayHi : null,
                                    icon: Icon(
                                      Icons.waving_hand_rounded,
                                      size: 16,
                                    ),
                                    label: Text(sayHiLabel),
                                  ),
                                  if (isDemo) ...[
                                    SizedBox(height: 6),
                                    Text(
                                      'DEMO TICKET · SWITCH TO LIVE FOR REAL INTROS',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 8.5,
                                        color: _OrbitPalette.paperMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: onPrintAnother,
                        icon: Icon(Icons.refresh_rounded, size: 17),
                        label: Text('Print another'),
                      ),
                      SizedBox(width: 10),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: _OrbitPalette.textSoft,
                        ),
                        onPressed: onClose,
                        child: Text('Close'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String left;
  final String right;

  const _ReceiptRow({required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            left,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _OrbitPalette.paperMuted,
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '................................',
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  color: _OrbitPalette.paperRule,
                ),
              ),
            ),
          ),
          Flexible(
            child: Text(
              right,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: _OrbitPalette.paperInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      '--------------------------------------------------------',
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        color: _OrbitPalette.paperRule,
        letterSpacing: 1.0,
      ),
    );
  }
}

class _SawtoothReceiptClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const toothWidth = 12.0;
    const toothHeight = 9.0;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - toothHeight);

    var x = size.width;
    var down = true;
    while (x > 0) {
      final nextX = math.max(0.0, x - toothWidth / 2);
      final y = down ? size.height : size.height - toothHeight;
      path.lineTo(nextX, y);
      x = nextX;
      down = !down;
    }

    path
      ..lineTo(0, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _BarcodePainter extends CustomPainter {
  final int seed;

  const _BarcodePainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final paint = Paint()..color = _OrbitPalette.paperInk.withValues(alpha: 0.85);
    var x = 8.0;
    while (x < size.width - 10) {
      final barW = rng.nextDouble() * 2.8 + 1.0;
      canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
      x += barW + rng.nextDouble() * 3.2 + 1.4;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter old) => old.seed != seed;
}
