import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'inventory_item.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'item_dialog.dart';
import 'name_dialog.dart';
import 'room_stage.dart';
import 'room_editor.dart';
import 'item_photos_stub.dart' if (dart.library.io) 'item_photos_io.dart';
import 'room_drawer.dart';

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
    : drawers = [
        RoomDrawer(
          'Drawer',
          const Offset(.12, .60),
          sampleItems.map((name) => InventoryItem(name)).toList(),
        ),
      ];

  _Room.withDrawers(this.name, this.drawers);
  factory _Room.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('drawers')) {
      return _Room(
        json['name'] as String,
        List<String>.from(json['items'] as List),
      );
    }
    return _Room.withDrawers(json['name'] as String, [
      for (final d in json['drawers'] as List)
        RoomDrawer.fromJson(d as Map<String, dynamic>),
    ]);
  }
  final String name;
  final List<RoomDrawer> drawers;
  Iterable<InventoryItem> get items => drawers.expand((d) => d.items);
  _Room withItems(int index, List<InventoryItem> items) {
    final updated = List.of(drawers);
    updated[index] = drawers[index].copyWith(items: items);
    return _Room.withDrawers(name, updated);
  }

  Map<String, Object> toJson() => {'name': name, 'drawers': drawers};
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
  bool _choosingFurniture = false;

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
      try {
        await prepareItemPhotos({
          for (final rooms in _profiles.values)
            for (final room in rooms)
              for (final item in room.items)
                if (item.photo != null) item.photo!,
        });
      } catch (_) {
        // Inventory stays usable if photo storage is temporarily unavailable.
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

  void _selectProfile(String profile) {
    if (_profile == profile) return;
    setState(() {
      _choosingFurniture = false;
      _profile = profile;
      _roomIndex = 0;
    });
    _stageKey.currentState?.reset();
  }

  Future<void> _addProfile() async {
    if (_saving) return;
    final name = await showNameDialog(
      context,
      'Add profile',
      'Profile name',
      'Add',
    );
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
    setState(() => _choosingFurniture = false);
    final room = _room;
    final dark = Theme.of(context).brightness == Brightness.dark;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RoomEditor(
          name: room.name,
          drawers: room.drawers,
          dark: dark,
          onSave: (name, drawers) => _saveInventory(
            _replaceRoom(profile, index, _Room.withDrawers(name, drawers)),
          ),
        ),
      ),
    );
  }

  void _chooseFurniture() {
    if (_saving) return;
    if (_room.drawers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add furniture in Edit room first.')),
      );
      return;
    }
    setState(() => _choosingFurniture = !_choosingFurniture);
  }

  Future<InventoryItem?> _addItem(
    String profile,
    int index,
    int drawerIndex,
  ) async {
    if (_saving) return null;
    setState(() => _choosingFurniture = false);
    final room = _profiles[profile]![index];
    final drawer = room.drawers[drawerIndex];
    final name = await showItemDialog(context, 'Add to ${drawer.name}', 'Add');
    if (!mounted || name == null) return null;
    final saved = await _saveInventory(
      _replaceRoom(
        profile,
        index,
        room.withItems(drawerIndex, [...drawer.items, name]),
      ),
    );
    if (!mounted || !saved) return null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added to ${drawer.name} in ${room.name}.')),
    );
    return name;
  }

  Future<bool> _updateItem(
    String profile,
    int roomIndex,
    int drawerIndex,
    int itemIndex,
    InventoryItem? name,
  ) {
    final room = _profiles[profile]![roomIndex];
    final items = List.of(room.drawers[drawerIndex].items);
    if (name == null) {
      items.removeAt(itemIndex);
    } else {
      items[itemIndex] = name;
    }
    return _saveInventory(
      _replaceRoom(profile, roomIndex, room.withItems(drawerIndex, items)),
    );
  }

  void _search() {
    showSearch<void>(context: context, delegate: _InventorySearch(_profiles));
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
    final profile = _profile;
    final roomIndex = _roomIndex;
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
                                  dark: dark,
                                  drawers: _room.drawers,
                                  onEdit: _editRoom,
                                  choosingFurniture: _choosingFurniture,
                                  onAddItem: (drawerIndex) =>
                                      _addItem(profile, roomIndex, drawerIndex),
                                  onUpdateItem: (drawerIndex, index, name) =>
                                      _updateItem(
                                        profile,
                                        roomIndex,
                                        drawerIndex,
                                        index,
                                        name,
                                      ),
                                ),
                                Text(
                                  _choosingFurniture
                                      ? 'Tap highlighted furniture to add your item'
                                      : 'Drag to rotate · pinch to zoom',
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
                                          setState(() {
                                            _roomIndex = index;
                                            _choosingFurniture = false;
                                          });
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
                                onPressed: _chooseFurniture,
                                icon: Icon(
                                  _choosingFurniture ? Icons.close : Icons.add,
                                  size: 19,
                                ),
                                label: Text(
                                  _choosingFurniture ? 'Cancel' : 'Add item',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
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
  _InventorySearch(this.profiles)
    : super(searchFieldLabel: 'Find something...');

  final Map<String, List<_Room>> profiles;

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
    final rows = <({String title, String? furniture, InventoryItem? item})>[];
    for (final profile in profiles.entries) {
      for (final room in profile.value) {
        var hasHeading = false;
        for (final piece in room.drawers) {
          for (final item in piece.items) {
            if (!item.name.toLowerCase().contains(term)) continue;
            if (!hasHeading) {
              rows.add((
                title: '${profile.key} · ${room.name}',
                furniture: null,
                item: null,
              ));
              hasHeading = true;
            }
            rows.add((title: item.name, furniture: piece.name, item: item));
          }
        }
      }
    }
    if (rows.isEmpty) return const Center(child: Text('No items found'));
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row.furniture == null) {
          return Semantics(
            header: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    row.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          );
        }
        return ListTile(
          leading: ExcludeSemantics(child: ItemPicture(row.item!, size: 32)),
          title: Text(row.title),
          subtitle: Text(row.furniture!),
        );
      },
    );
  }
}
