import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/domain/entry.dart';
import 'package:unfinished/ui/edit_entry_screen.dart';
import 'package:unfinished/ui/entry_tile.dart';
import 'package:unfinished/ui/to_buy_list.dart';

/// The two lists, *In progress* and *To start*, with a type filter, and the
/// *To buy* tab with the manga volumes still to buy.
class HomeScreen extends StatefulWidget {
  /// Creates the home screen on top of [repository].
  const HomeScreen({required this.repository, super.key});

  /// Where the entries are stored.
  final EntryRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this)
    // The filter and Add follow the selected tab.
    ..addListener(() => setState(() {}));
  late final Stream<List<Entry>> _inProgress = widget.repository.watch(
    EntryStatus.inProgress,
  );
  late final Stream<List<Entry>> _toStart = widget.repository.watch(
    EntryStatus.toStart,
  );
  late final Stream<List<Entry>> _toBuy = widget.repository.watchToBuy();

  /// The *To buy* tab holds only manga and adds nothing, so it has no type
  /// filter and no *Add* button.
  bool get _onToBuy => _tabs.index == 2;

  /// Selected type filter; `null` means all types.
  MediaType? _filter;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  /// Opens the add/edit screen; after *Finished* or *Delete* offers *Undo*.
  Future<void> _openEditor({Entry? entry}) async {
    final repository = widget.repository;
    final removal = await Navigator.of(context).push<Removal>(
      MaterialPageRoute(
        builder: (_) => EditEntryScreen(
          repository: repository,
          entry: entry,
          // The To buy tab only opens existing entries, so its index never
          // picks the list of a new one.
          newStatus: _tabs.index == 0
              ? EntryStatus.inProgress
              : EntryStatus.toStart,
        ),
      ),
    );
    if (removal == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(removal.message),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repository.restore(removal.entry),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Unfinished'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'In progress'),
            Tab(text: 'To start'),
            Tab(text: 'To buy'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!_onToBuy)
            _FilterChips(
              selected: _filter,
              onSelected: (type) => setState(() => _filter = type),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _EntryList(
                  stream: _inProgress,
                  filter: _filter,
                  emptyText: 'Nothing in progress.',
                  onTap: (e) => _openEditor(entry: e),
                  onIncrement: (e) => widget.repository.increment(e.id!),
                ),
                _EntryList(
                  stream: _toStart,
                  filter: _filter,
                  emptyText: 'Nothing to start.',
                  onTap: (e) => _openEditor(entry: e),
                ),
                ToBuyList(
                  stream: _toBuy,
                  onOpen: (e) => _openEditor(entry: e),
                  onBought: (e, volume) =>
                      widget.repository.markBought(e.id!, volume),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _onToBuy
          ? null
          : FloatingActionButton(
              tooltip: 'Add',
              onPressed: () => _openEditor(),
              child: const Icon(Icons.add),
            ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final MediaType? selected;
  final ValueChanged<MediaType?> onSelected;

  static const _labels = {
    null: 'All',
    MediaType.manga: 'Manga',
    MediaType.series: 'Series',
    MediaType.book: 'Book',
    MediaType.film: 'Film',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          for (final MapEntry(key: type, value: label) in _labels.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(label),
                selected: selected == type,
                onSelected: (_) => onSelected(type),
              ),
            ),
        ],
      ),
    );
  }
}

/// How long the list keeps its order after the last `+1` tap, so quick
/// repeated taps stay on the same row instead of following the re-sort.
const _holdOrderFor = Duration(seconds: 2);

class _EntryList extends StatefulWidget {
  const _EntryList({
    required this.stream,
    required this.filter,
    required this.emptyText,
    required this.onTap,
    this.onIncrement,
  });

  final Stream<List<Entry>> stream;
  final MediaType? filter;
  final String emptyText;
  final ValueChanged<Entry> onTap;

  /// `+1` handler, used for manga and series only.
  final ValueChanged<Entry>? onIncrement;

  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  /// Ids in the order shown when the user started tapping `+1`; `null` when
  /// the list follows the database order.
  List<int>? _heldOrder;
  Timer? _release;
  List<Entry> _shown = const [];

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  void _increment(Entry e, ValueChanged<Entry> onIncrement) {
    _heldOrder ??= [for (final s in _shown) s.id!];
    _release?.cancel();
    _release = Timer(_holdOrderFor, () {
      if (mounted) setState(() => _heldOrder = null);
    });
    onIncrement(e);
  }

  List<Entry> _ordered(List<Entry> entries) {
    final held = _heldOrder;
    if (held == null) return entries;
    int rank(Entry e) {
      final i = held.indexOf(e.id!);
      return i == -1 ? -1 : i; // entries added meanwhile go on top
    }

    return [...entries]..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Entry>>(
      stream: widget.stream,
      builder: (context, snapshot) {
        final all = snapshot.data;
        if (all == null) return const SizedBox.shrink();
        final filter = widget.filter;
        final entries = _ordered([
          for (final e in all)
            if (filter == null || e.type == filter) e,
        ]);
        _shown = entries;
        if (entries.isEmpty) return Center(child: Text(widget.emptyText));
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            final canIncrement =
                e.type == MediaType.manga || e.type == MediaType.series;
            final increment = widget.onIncrement;
            return EntryTile(
              key: ValueKey(e.id),
              entry: e,
              onTap: () => widget.onTap(e),
              onIncrement: canIncrement && increment != null
                  ? () => _increment(e, increment)
                  : null,
            );
          },
        );
      },
    );
  }
}
