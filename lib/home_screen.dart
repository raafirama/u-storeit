import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'room_stage.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _Room {
  _Room(this.name, [List<String> sampleItems = const []])
    : items = List.of(sampleItems);

  factory _Room.fromJson(Map<String, dynamic> json) =>
      _Room(json['name'] as String, List<String>.from(json['items'] as List));

  final String name;
  final List<String> items;

  Map<String, Object> toJson() => {'name': name, 'items': items};
}

class _HomeScreenState extends State<HomeScreen> {
  static const _storageKey = 'tuckspace.inventory.v1';
  var _profiles = <String, List<_Room>>{
    'Home': [
      _Room('Bedroom', [
        'Watch',
        'Keys',
        'Pencil',
        'Camera',
        'Cable',
        'Notebook',
        'Glasses',
        'USB',
      ]),
      _Room('Living room', ['Remote', 'Playing cards']),
      _Room('Storage', ['Tape measure']),
    ],
    'Work': [
      _Room('Office', ['Badge', 'Adapter']),
      _Room('Supply room', ['Stapler']),
    ],
  };
  String _profile = 'Home';
  int _roomIndex = 0;
  final _stageKey = GlobalKey<RoomStageState>();
  SharedPreferences? _storage;
  bool _loadFailed = false;
  bool _saving = false;

  List<_Room> get _rooms => _profiles[_profile]!;
  _Room get _room => _rooms[_roomIndex];

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    try {
      final storage = await SharedPreferences.getInstance();
      final saved = storage.getString(_storageKey);
      if (saved != null) {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        final restored = json.map(
          (profile, rooms) => MapEntry(
            profile,
            (rooms as List)
                .map((room) => _Room.fromJson(room as Map<String, dynamic>))
                .toList(),
          ),
        );
        if (!restored.containsKey('Home') ||
            restored.values.any((rooms) => rooms.isEmpty)) {
          throw const FormatException('Invalid inventory');
        }
        if (!mounted) return;
        _profiles = restored;
      }
      if (mounted) setState(() => _storage = storage);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<bool> _saveInventory(Map<String, List<_Room>> updated) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      if (!await _storage!.setString(_storageKey, jsonEncode(updated))) {
        throw StateError('Storage write failed');
      }
      if (!mounted) return false;
      setState(() => _profiles = updated);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Please try again.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, List<_Room>> _replaceRoom(String profile, int index, _Room room) {
    final rooms = List.of(_profiles[profile]!);
    rooms[index] = room;
    return {..._profiles, profile: rooms};
  }

  Future<String?> _prompt(
    String title,
    String label,
    String action, {
    String initial = '',
  }) {
    var value = initial;
    return showDialog<String>(
      context: context,
      builder: (context) {
        void submit() {
          final name = value.trim();
          if (name.isNotEmpty) Navigator.pop(context, name);
        }

        return AlertDialog(
          title: Text(title),
          content: TextFormField(
            autofocus: true,
            initialValue: initial,
            maxLength: 40,
            decoration: InputDecoration(labelText: label),
            onChanged: (text) => value = text,
            onFieldSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: Text(action)),
          ],
        );
      },
    );
  }

  void _selectProfile(String profile) {
    if (_profile == profile) return;
    setState(() {
      _profile = profile;
      _roomIndex = 0;
    });
    _stageKey.currentState?.reset();
  }

  Future<void> _addProfile() async {
    if (_saving) return;
    final name = await _prompt('Add profile', 'Profile name', 'Add');
    if (!mounted || name == null) return;
    if (_profiles.keys.any(
      (profile) => profile.toLowerCase() == name.toLowerCase(),
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That profile already exists.')),
      );
      return;
    }
    if (await _saveInventory({
      ..._profiles,
      name: [_Room('My room')],
    })) {
      _selectProfile(name);
    }
  }

  Future<void> _editRoom() async {
    if (_saving) return;
    final profile = _profile;
    final index = _roomIndex;
    final room = _room;
    final name = await _prompt(
      'Edit room',
      'Room name',
      'Save',
      initial: room.name,
    );
    if (!mounted || name == null) return;
    await _saveInventory(_replaceRoom(profile, index, _Room(name, room.items)));
  }

  Future<void> _addItem() async {
    if (_saving) return;
    final profile = _profile;
    final index = _roomIndex;
    final room = _room;
    final name = await _prompt('Add item', 'Item name', 'Add');
    if (!mounted || name == null) return;
    final saved = await _saveInventory(
      _replaceRoom(profile, index, _Room(room.name, [...room.items, name])),
    );
    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added to the drawer in ${room.name}.')),
    );
  }

  void _search() {
    showSearch<void>(context: context, delegate: _InventorySearch(_rooms));
  }

  void _settings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => _SettingsSheet(
        selected: widget.themeMode,
        onChanged: widget.onThemeChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_storage == null) {
      return Scaffold(
        body: Center(
          child: _loadFailed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load your inventory.'),
                    TextButton(
                      onPressed: () {
                        setState(() => _loadFailed = false);
                        _loadInventory();
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final itemCount = _room.items.length;
    final ink = dark ? const Color(0xfff6f7f2) : const Color(0xff303b53);
    final muted = dark ? const Color(0xffbdc7bd) : const Color(0xff5d6a82);
    final controls = dark ? const Color(0xffe6edd9) : const Color(0xbaffffff);
    final accent = dark ? const Color(0xffc5ff00) : const Color(0xffcedcf2);
    final controlInk = dark ? const Color(0xff253126) : ink;
    final outline = dark ? const Color(0xff606b64) : Colors.white;
    final themeAsset = dark ? 'afterglow' : 'porcelain';
    final pill = FilledButton.styleFrom(
      backgroundColor: controls,
      foregroundColor: controlInk,
      side: BorderSide(color: outline),
      padding: const EdgeInsets.symmetric(horizontal: 13),
      minimumSize: const Size(44, 44),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: dark
                    ? const [
                        Color(0xff16191b),
                        Color(0xff242b2b),
                        Color(0xff171c19),
                      ]
                    : const [
                        Color(0xfff8f7fb),
                        Color(0xffe3ecfa),
                        Color(0xfff1e0f0),
                      ],
              ),
            ),
          ),
          Positioned(
            top: 82,
            left: -148,
            width: 488,
            height: 513,
            child: Image.asset('assets/room/$themeAsset-left.png'),
          ),
          Positioned(
            top: 355,
            right: -164,
            width: 460,
            height: 490,
            child: Image.asset('assets/room/$themeAsset-right.png'),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: LayoutBuilder(
                  builder: (context, bounds) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (bounds.maxHeight - 38).clamp(
                          0.0,
                          double.infinity,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: dark
                                            ? const Color(0xff30383b)
                                            : controls,
                                        border: Border.all(color: outline),
                                        borderRadius: BorderRadius.circular(26),
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        reverse: _profiles.length > 2,
                                        child: Row(
                                          children: [
                                            for (final profile
                                                in _profiles.keys)
                                              Semantics(
                                                selected: profile == _profile,
                                                child: TextButton(
                                                  onPressed: () =>
                                                      _selectProfile(profile),
                                                  style: TextButton.styleFrom(
                                                    backgroundColor:
                                                        profile == _profile
                                                        ? (dark
                                                              ? const Color(
                                                                  0xffddf7a6,
                                                                )
                                                              : const Color(
                                                                  0xffd6e7fa,
                                                                ))
                                                        : Colors.transparent,
                                                    foregroundColor:
                                                        profile == _profile
                                                        ? controlInk
                                                        : muted,
                                                    minimumSize: const Size(
                                                      76,
                                                      34,
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                        ),
                                                  ),
                                                  child: Text(profile),
                                                ),
                                              ),
                                            IconButton(
                                              tooltip: 'Add profile',
                                              onPressed: _addProfile,
                                              color: dark ? ink : controlInk,
                                              icon: const Icon(
                                                Icons.add,
                                                size: 19,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  IconButton.filled(
                                    tooltip: 'Settings',
                                    style: pill,
                                    onPressed: _settings,
                                    icon: const Icon(Icons.settings_outlined),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              Text(
                                'Your space',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 31,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_room.name} · $itemCount ${itemCount == 1 ? 'item' : 'items'}',
                                style: TextStyle(color: muted),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: Column(
                              children: [
                                RoomStage(
                                  key: _stageKey,
                                  asset: 'assets/room/$themeAsset.svg',
                                  dark: dark,
                                  items: _room.items,
                                  onEdit: _editRoom,
                                ),
                                Text(
                                  'Drag to rotate · pinch to zoom',
                                  style: TextStyle(color: muted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Tooltip(
                                    message: 'Edit room',
                                    child: FilledButton.icon(
                                      style: pill,
                                      onPressed: _editRoom,
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 17,
                                      ),
                                      label: const Text('Edit'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Align(
                                      child: PopupMenuButton<int>(
                                        tooltip: 'Choose room',
                                        initialValue: _roomIndex,
                                        onSelected: (index) {
                                          setState(() => _roomIndex = index);
                                          _stageKey.currentState?.reset();
                                        },
                                        itemBuilder: (context) => [
                                          for (final (index, room)
                                              in _rooms.indexed)
                                            PopupMenuItem(
                                              value: index,
                                              child: Text(room.name),
                                            ),
                                        ],
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 44,
                                            maxWidth: 178,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: controls,
                                            border: Border.all(color: outline),
                                            borderRadius: BorderRadius.circular(
                                              24,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  _room.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: controlInk,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Icon(
                                                Icons.expand_more,
                                                size: 18,
                                                color: controlInk,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 76,
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: IconButton.filled(
                                        tooltip: 'Reset camera',
                                        onPressed: () =>
                                            _stageKey.currentState?.reset(),
                                        style: pill,
                                        icon: const Icon(
                                          Icons.refresh,
                                          size: 21,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${(_roomIndex + 1).toString().padLeft(2, '0')} / ${_rooms.length.toString().padLeft(2, '0')} rooms',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: muted, fontSize: 11),
                              ),
                              const SizedBox(height: 22),
                              FilledButton(
                                style: pill.copyWith(
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, 48),
                                  ),
                                ),
                                onPressed: _search,
                                child: const Row(
                                  children: [
                                    Icon(Icons.search, size: 20),
                                    SizedBox(width: 9),
                                    Text('Find something...'),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: controlInk,
                                  minimumSize: const Size(0, 50),
                                ),
                                onPressed: _addItem,
                                icon: const Icon(Icons.add, size: 19),
                                label: const Text(
                                  'Add item',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.selected, required this.onChanged});

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onChanged;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late ThemeMode _selected = widget.selected;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text('Appearance'),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ],
            selected: {_selected},
            onSelectionChanged: (selection) {
              setState(() => _selected = selection.single);
              widget.onChanged(_selected);
            },
          ),
        ],
      ),
    ),
  );
}

class _InventorySearch extends SearchDelegate<void> {
  _InventorySearch(this.rooms) : super(searchFieldLabel: 'Find something...');

  final List<_Room> rooms;

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Clear search',
      onPressed: () => query = '',
      icon: const Icon(Icons.clear),
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _matches(context);

  @override
  Widget buildSuggestions(BuildContext context) => _matches(context);

  Widget _matches(BuildContext context) {
    final term = query.trim().toLowerCase();
    final matches = [
      for (final room in rooms)
        for (final item in room.items)
          if (item.toLowerCase().contains(term)) (item, room.name),
    ];
    if (matches.isEmpty) return const Center(child: Text('No items found'));
    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final (item, room) = matches[index];
        return ListTile(title: Text(item), subtitle: Text('$room · Drawer'));
      },
    );
  }
}
