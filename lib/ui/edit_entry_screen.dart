import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/domain/entry.dart';

/// What the edit screen removed, so the home screen can offer *Undo*.
final class Removal {
  /// Creates the result for [entry], with the snackbar [message].
  const Removal(this.entry, this.message);

  /// The entry as it was before removal.
  final Entry entry;

  /// Text shown in the snackbar.
  final String message;
}

/// Adds a new entry or edits, starts, finishes or deletes an existing one.
///
/// Pops with a [Removal] after *Finished* or *Delete*, otherwise with `null`.
class EditEntryScreen extends StatefulWidget {
  /// Edits [entry], or creates a new entry on the [newStatus] list.
  const EditEntryScreen({
    required this.repository,
    required this.newStatus,
    this.entry,
    super.key,
  });

  /// Where the entries are stored.
  final EntryRepository repository;

  /// The entry being edited; `null` for a new one.
  final Entry? entry;

  /// The list a new entry goes on.
  final EntryStatus newStatus;

  @override
  State<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends State<EditEntryScreen> {
  final _form = GlobalKey<FormState>();
  late MediaType _type;
  late EntryStatus _status;
  late final TextEditingController _title;
  late final TextEditingController _volume;
  late final TextEditingController _season;
  late final TextEditingController _episode;
  late final TextEditingController _page;
  late final TextEditingController _minute;
  late final TextEditingController _note;
  late final TextEditingController _toBuy;

  /// Manga volumes still to buy, as edited; stored with *Save*.
  late List<int> _missingVolumes;

  /// Why the text in the volumes-to-buy field was refused; `null` if it was not.
  String? _toBuyError;

  bool get _isNew => widget.entry == null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _type = e?.type ?? MediaType.manga;
    _status = e?.status ?? widget.newStatus;
    // A new in-progress entry starts at volume 1 / S1 E1.
    final first = e == null && _status == EntryStatus.inProgress ? '1' : '';
    String text(int? n, [String fallback = '']) => n?.toString() ?? fallback;
    _title = TextEditingController(text: e?.title ?? '');
    _volume = TextEditingController(text: text(e?.volume, first));
    _season = TextEditingController(text: text(e?.season, first));
    _episode = TextEditingController(text: text(e?.episode, first));
    _page = TextEditingController(text: text(e?.page));
    _minute = TextEditingController(text: text(e?.minute));
    _note = TextEditingController(text: e?.note ?? '');
    _toBuy = TextEditingController();
    _missingVolumes = [...?e?.missingVolumes];
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _volume,
      _season,
      _episode,
      _page,
      _minute,
      _note,
      _toBuy,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Entry _fromForm() => Entry(
    id: widget.entry?.id,
    type: _type,
    title: _title.text,
    status: _status,
    volume: int.tryParse(_volume.text),
    season: int.tryParse(_season.text),
    episode: int.tryParse(_episode.text),
    page: int.tryParse(_page.text),
    minute: int.tryParse(_minute.text),
    note: _note.text,
    missingVolumes: _missingVolumes,
    createdAt: widget.entry?.createdAt,
    updatedAt: widget.entry?.updatedAt,
  ).normalized();

  /// True while a write is running: further taps on Save, Finished or Delete
  /// are ignored, so a double tap neither writes twice nor pops twice.
  bool _busy = false;

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    // Text typed in the volumes-to-buy field without *Add* is added too,
    // instead of being lost.
    if (_type == MediaType.manga &&
        _toBuy.text.trim().isNotEmpty &&
        !_addToBuy()) {
      return;
    }
    final entry = _fromForm();
    if (entry.problems().isNotEmpty) return;
    _busy = true;
    if (_isNew) {
      await widget.repository.add(entry);
    } else {
      await widget.repository.save(entry);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove(String message) async {
    if (_busy) return;
    _busy = true;
    final removed = await widget.repository.remove(widget.entry!.id!);
    if (!mounted) return;
    Navigator.of(context)
        .pop(removed == null ? null : Removal(removed, message));
  }

  /// Adds the volume or range typed in the volumes-to-buy field, or shows
  /// why it was refused; returns whether it was added. Duplicates are ignored.
  bool _addToBuy() {
    final (:volumes, :problem) = parseVolumes(_toBuy.text);
    setState(() {
      _toBuyError = switch (problem) {
        null => null,
        VolumeInputProblem.malformed => 'Enter a volume or a range, e.g. 5-9',
        VolumeInputProblem.tooSmall => 'Must be at least 1',
        VolumeInputProblem.rangeTooLong =>
          'At most $maxVolumeRange volumes at a time',
      };
      if (problem != null) return;
      _missingVolumes = {..._missingVolumes, ...volumes}.toList()..sort();
      _toBuy.clear();
    });
    return problem == null;
  }

  void _start() {
    final started = _fromForm().started();
    setState(() {
      _status = started.status;
      _volume.text = started.volume?.toString() ?? '';
      _season.text = started.season?.toString() ?? '';
      _episode.text = started.episode?.toString() ?? '';
    });
  }

  void _nextSeason() {
    final next = _fromForm().nextSeason();
    setState(() {
      _season.text = '${next.season}';
      _episode.text = '${next.episode}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final inProgress = _status == EntryStatus.inProgress;
    final saved = widget.entry;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New entry' : 'Edit entry'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a title' : null,
            ),
            const SizedBox(height: 16),
            SegmentedButton<MediaType>(
              segments: const [
                ButtonSegment(value: MediaType.manga, label: Text('Manga')),
                ButtonSegment(value: MediaType.series, label: Text('Series')),
                ButtonSegment(value: MediaType.book, label: Text('Book')),
                ButtonSegment(value: MediaType.film, label: Text('Film')),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _type = s.single),
            ),
            if (inProgress) ..._stopFields(),
            // Manga of both lists can have volumes to buy.
            if (_type == MediaType.manga) ..._toBuyFields(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),
            if (saved != null &&
                saved.status == EntryStatus.toStart &&
                !inProgress)
              FilledButton.tonal(onPressed: _start, child: const Text('Start')),
            if (saved != null && _type == MediaType.series && inProgress)
              OutlinedButton(
                onPressed: _nextSeason,
                child: const Text('Next season'),
              ),
            if (saved != null && saved.status == EntryStatus.inProgress)
              FilledButton.tonal(
                onPressed: () => _remove('Marked as finished'),
                child: const Text('Finished'),
              ),
            if (saved != null)
              TextButton(
                onPressed: () => _remove('Deleted'),
                child: const Text('Delete'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _stopFields() => switch (_type) {
    MediaType.manga => [_number(_volume, 'Volume', required: 'Enter a volume')],
    MediaType.series => [
      _number(_season, 'Season', required: 'Enter a season'),
      _number(_episode, 'Episode', required: 'Enter an episode'),
    ],
    MediaType.book => [_number(_page, 'Page (optional)')],
    MediaType.film => [_number(_minute, 'Minute (optional)', min: 0)],
  };

  List<Widget> _toBuyFields() => [
    Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextFormField(
        controller: _toBuy,
        decoration: InputDecoration(
          labelText: 'Volumes to buy',
          hintText: 'e.g. 7 or 5-9',
          errorText: _toBuyError,
          suffixIcon: TextButton(
            onPressed: _addToBuy,
            child: const Text('Add'),
          ),
        ),
        // `signed` puts a minus key on the number pad, for ranges.
        keyboardType: const TextInputType.numberWithOptions(signed: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9 -]')),
          LengthLimitingTextInputFormatter(15),
        ],
        onFieldSubmitted: (_) => _addToBuy(),
      ),
    ),
    if (_missingVolumes.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final v in _missingVolumes)
              InputChip(
                label: Text('Vol. $v'),
                deleteButtonTooltipMessage: 'Remove volume $v',
                onDeleted: () => setState(() => _missingVolumes.remove(v)),
              ),
          ],
        ),
      ),
  ];

  Widget _number(
    TextEditingController controller,
    String label, {
    String? required,
    int min = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextFormField(
        key: ValueKey(label),
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        validator: (v) {
          final n = int.tryParse(v ?? '');
          if (n == null) return required;
          if (n >= min) return null;
          return min == 0 ? 'Must be 0 or more' : 'Must be at least 1';
        },
      ),
    );
  }
}
