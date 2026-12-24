import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/mock_data.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class SearchScreen extends StatefulWidget {
  final AppStore store;
  final void Function(String participantId) onOpenChat;

  const SearchScreen({required this.store, required this.onOpenChat});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late SearchFilters _filters;
  final _queryCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filters = SearchFilters(city: widget.store.currentUser.city);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  void _clear() {
    _queryCtrl.clear();
    setState(() => _filters = SearchFilters());
  }

  @override
  Widget build(BuildContext context) {
    final users = widget.store.visibleUsers;
    final locationBands = widget.store.locationBands;
    final locationOrder = widget.store.locationOrder;
    final results = filterProfiles(
      profiles: widget.store.allUsers,
      filters: _filters,
      currentUser: widget.store.currentUser,
      blockedIds: widget.store.blockedIds,
      locationBands: locationBands,
      locationOrder: locationOrder,
    );

    final fallback = results.isEmpty
        ? (users
                .where(
                  (u) => isWithinDiscoveryRange(
                    widget.store.currentUser,
                    u,
                    locationBands: locationBands,
                  ),
                )
                .toList()
              ..sort((a, b) {
                final byLocation = compareLocationPriority(
                  a,
                  b,
                  widget.store.currentUser,
                  locationBands: locationBands,
                  locationOrder: locationOrder,
                );
                if (byLocation != 0) return byLocation;
                return matchingScore(widget.store.currentUser, b)
                    .compareTo(matchingScore(widget.store.currentUser, a));
              }))
            .where((u) => _filters.city.isEmpty || u.city == _filters.city)
            .take(3)
            .toList()
        : <Profile>[];

    final cities = users.map((u) => u.city).toSet().toList()..sort();
    final colleges = users
        .map((u) => u.college)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final hometowns = users
        .map((u) => u.hometown)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text('Find your people'),
        actions: [
          if (_filters.hasAnyFilter)
            TextButton(onPressed: _clear, child: Text('Clear')),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => widget.store.refreshFromSupabase(),
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
          TextField(
            controller: _queryCtrl,
            decoration: InputDecoration(
              hintText: 'Search name, college, hometown, language...',
              prefixIcon: Icon(Icons.search, size: 19),
            ),
            onChanged: (v) =>
                setState(() => _filters = _filters.copyWith(query: v)),
          ),
          SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: Text('Verified only'),
                  selected: _filters.verifiedOnly,
                  onSelected: (v) => setState(
                      () => _filters = _filters.copyWith(verifiedOnly: v)),
                ),
                SizedBox(width: 8),
                _pickerChip(
                  label: _filters.areaBand.isEmpty
                      ? 'Area band'
                      : _filters.areaBand,
                  active: _filters.areaBand.isNotEmpty,
                  options: [
                    '',
                    'Same area',
                    'Same postal area',
                    'Nearby',
                    'Same city',
                  ],
                  emptyLabel: 'Any area',
                  onPick: (v) =>
                      setState(() => _filters = _filters.copyWith(areaBand: v)),
                ),
                SizedBox(width: 8),
                _pickerChip(
                  label: _filters.city.isEmpty ? 'City' : _filters.city,
                  active: _filters.city.isNotEmpty,
                  options: ['', ...cities],
                  emptyLabel: 'Any city',
                  onPick: (v) =>
                      setState(() => _filters = _filters.copyWith(city: v)),
                ),
                SizedBox(width: 8),
                _pickerChip(
                  label:
                      _filters.college.isEmpty ? 'College' : _filters.college,
                  active: _filters.college.isNotEmpty,
                  options: ['', ...colleges],
                  emptyLabel: 'Any college',
                  onPick: (v) =>
                      setState(() => _filters = _filters.copyWith(college: v)),
                ),
                SizedBox(width: 8),
                _pickerChip(
                  label: _filters.hometown.isEmpty
                      ? 'Hometown'
                      : _filters.hometown,
                  active: _filters.hometown.isNotEmpty,
                  options: ['', ...hometowns],
                  emptyLabel: 'Any hometown',
                  onPick: (v) =>
                      setState(() => _filters = _filters.copyWith(hometown: v)),
                ),
                SizedBox(width: 8),
                _pickerChip(
                  label: _filters.language.isEmpty
                      ? 'Language'
                      : _filters.language,
                  active: _filters.language.isNotEmpty,
                  options: ['', ...languageOptions],
                  emptyLabel: 'Any language',
                  onPick: (v) =>
                      setState(() => _filters = _filters.copyWith(language: v)),
                ),
              ],
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 14, color: MitraColors.green),
              SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Only coarse area matches shown — never exact pincode, km, or streets.',
                  style: TextStyle(fontSize: 11, color: MitraColors.muted),
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Text(
            '${results.length} ${results.length == 1 ? 'person' : 'people'} found',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: MitraColors.ink,
            ),
          ),
          SizedBox(height: 10),
          if (results.isEmpty) ...[
            EmptyStateCard(
              icon: Icons.search_off_rounded,
              title: 'No exact matches yet',
              description:
                  'Those filters were a bit too narrow — try clearing one or check these nearby peers instead.',
              actionLabel: 'Clear filters',
              onAction: _clear,
            ),
            if (fallback.isNotEmpty) ...[
              SizedBox(height: 18),
              Text(
                'Suggested nearby instead',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: MitraColors.ink,
                ),
              ),
              SizedBox(height: 10),
              ...fallback.map((p) => _card(p)),
            ],
          ] else
            ...results.map((p) => _card(p)),
        ],
        ),
      ),
    );
  }

  Widget _pickerChip({
    required String label,
    required bool active,
    required List<String> options,
    required String emptyLabel,
    required ValueChanged<String> onPick,
  }) {
    return PopupMenuButton<String>(
      onSelected: onPick,
      itemBuilder: (_) => options
          .map((o) => PopupMenuItem(
                value: o,
                child: Text(o.isEmpty ? emptyLabel : o),
              ))
          .toList(),
      child: Chip(
        backgroundColor: active ? MitraColors.violetSoft : Colors.white,
        side: BorderSide(
          color: active ? MitraColors.violet : MitraColors.line,
        ),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? MitraColors.violetDark : MitraColors.ink,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _card(Profile p) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: ProfileCard(
        profile: p,
        store: widget.store,
        onOpen: () => showProfileDetailSheet(
          context,
          store: widget.store,
          profile: p,
          onMessage: () {
            widget.store.ensureConversation(p.id);
            widget.onOpenChat(p.id);
          },
        ),
        onConnect: () => showIntroRequestSheet(
          context,
          store: widget.store,
          target: p,
        ),
        onMessage: () {
          widget.store.ensureConversation(p.id);
          widget.onOpenChat(p.id);
        },
      ),
    );
  }
}
