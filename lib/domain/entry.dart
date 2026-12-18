/// The kinds of title the app tracks.
enum MediaType {
  /// A manga, tracked by volume.
  manga,

  /// A TV series, tracked by season and episode.
  series,

  /// A book, optionally tracked by page.
  book,

  /// A film, optionally tracked by minute.
  film,
}

/// Which list an entry is on.
enum EntryStatus {
  /// Not begun yet.
  toStart,

  /// Begun and not finished.
  inProgress,
}

/// Something that makes an entry invalid.
enum EntryProblem {
  /// The title is empty or only spaces.
  emptyTitle,

  /// An in-progress manga has no volume.
  missingVolume,

  /// An in-progress series has no season.
  missingSeason,

  /// An in-progress series has no episode.
  missingEpisode,

  /// A volume, season, episode, page or missing volume below 1, or a minute
  /// below 0.
  numberTooSmall,
}

/// Why text typed as volumes to buy was refused by [parseVolumes].
enum VolumeInputProblem {
  /// Not a volume (`7`) nor a range (`5-9`).
  malformed,

  /// A volume below 1.
  tooSmall,

  /// A range of more than [maxVolumeRange] volumes.
  rangeTooLong,
}

/// The most volumes one range may add, so a typo such as `1-9999` cannot
/// fill the list.
const maxVolumeRange = 200;

/// A volume or a range of volumes; numbers have at most 6 digits, like the
/// volume field.
final _volumeInput = RegExp(r'^(\d{1,6})(?:\s*-\s*(\d{1,6}))?$');

/// Parses a single volume (`7`) or a range (`5-9`) typed as volumes to buy.
///
/// Returns the volumes in order, or no volumes and the [VolumeInputProblem].
({List<int> volumes, VolumeInputProblem? problem}) parseVolumes(String text) {
  const none = <int>[];
  final match = _volumeInput.firstMatch(text.trim());
  if (match == null) {
    return (volumes: none, problem: VolumeInputProblem.malformed);
  }
  final first = int.parse(match[1]!);
  final last = match[2] == null ? first : int.parse(match[2]!);
  if (first < 1) return (volumes: none, problem: VolumeInputProblem.tooSmall);
  if (last < first) {
    return (volumes: none, problem: VolumeInputProblem.malformed);
  }
  if (last - first + 1 > maxVolumeRange) {
    return (volumes: none, problem: VolumeInputProblem.rangeTooLong);
  }
  return (volumes: [for (var v = first; v <= last; v++) v], problem: null);
}

/// A title on one of the two lists, with where the user stopped.
final class Entry {
  /// Creates an entry. Use [normalized] before storing it.
  const Entry({
    this.id,
    required this.type,
    required this.title,
    required this.status,
    this.volume,
    this.season,
    this.episode,
    this.page,
    this.minute,
    this.note,
    this.missingVolumes = const [],
    this.createdAt,
    this.updatedAt,
  });

  /// Database id; `null` until stored.
  final int? id;

  /// What kind of title this is.
  final MediaType type;

  /// The title as the user typed it.
  final String title;

  /// Which list the entry is on.
  final EntryStatus status;

  /// Manga volume.
  final int? volume;

  /// Series season.
  final int? season;

  /// Series episode.
  final int? episode;

  /// Book page.
  final int? page;

  /// Film minute.
  final int? minute;

  /// Free-text note.
  final String? note;

  /// Manga volumes still to buy, on either list; sorted and without
  /// duplicates once [normalized].
  final List<int> missingVolumes;

  /// When the entry was first stored.
  final DateTime? createdAt;

  /// When the entry was last changed.
  final DateTime? updatedAt;

  /// Returns a copy with the given fields replaced (fields cannot be set to
  /// `null` this way; [normalized] clears the ones that do not apply).
  Entry copyWith({
    int? id,
    MediaType? type,
    String? title,
    EntryStatus? status,
    int? volume,
    int? season,
    int? episode,
    int? page,
    int? minute,
    String? note,
    List<int>? missingVolumes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Entry(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    status: status ?? this.status,
    volume: volume ?? this.volume,
    season: season ?? this.season,
    episode: episode ?? this.episode,
    page: page ?? this.page,
    minute: minute ?? this.minute,
    note: note ?? this.note,
    missingVolumes: missingVolumes ?? this.missingVolumes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Trims title and note (a blank note becomes `null`) and keeps only the
  /// stop-point fields of [type]; a to-start entry keeps none. Missing
  /// volumes are kept, sorted and deduplicated, on manga of both lists.
  Entry normalized() {
    final trimmedNote = note?.trim();
    final keep = status == EntryStatus.inProgress;
    return Entry(
      id: id,
      type: type,
      title: title.trim(),
      status: status,
      volume: keep && type == MediaType.manga ? volume : null,
      season: keep && type == MediaType.series ? season : null,
      episode: keep && type == MediaType.series ? episode : null,
      page: keep && type == MediaType.book ? page : null,
      minute: keep && type == MediaType.film ? minute : null,
      note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      missingVolumes: type == MediaType.manga
          ? ({...missingVolumes}.toList()..sort())
          : const [],
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// What is wrong with the normalized entry; empty when it can be stored.
  Set<EntryProblem> problems() {
    final e = normalized();
    final problems = <EntryProblem>{};
    if (e.title.isEmpty) problems.add(EntryProblem.emptyTitle);
    if (e.status == EntryStatus.inProgress) {
      if (e.type == MediaType.manga && e.volume == null) {
        problems.add(EntryProblem.missingVolume);
      }
      if (e.type == MediaType.series) {
        if (e.season == null) problems.add(EntryProblem.missingSeason);
        if (e.episode == null) problems.add(EntryProblem.missingEpisode);
      }
    }
    final tooSmall =
        [
          e.volume,
          e.season,
          e.episode,
          e.page,
          ...e.missingVolumes,
        ].any((n) => n != null && n < 1) ||
        (e.minute != null && e.minute! < 0);
    if (tooSmall) problems.add(EntryProblem.numberTooSmall);
    return problems;
  }

  /// Moves a to-start entry to in progress, at volume 1 or S1 E1 when the
  /// stop point is missing.
  Entry started() => copyWith(
    status: EntryStatus.inProgress,
    volume: type == MediaType.manga ? (volume ?? 1) : null,
    season: type == MediaType.series ? (season ?? 1) : null,
    episode: type == MediaType.series ? (episode ?? 1) : null,
  );

  /// Next volume (manga) or next episode (series) of an in-progress entry.
  ///
  /// Throws [StateError] for other types and for to-start entries.
  Entry incremented() {
    if (status != EntryStatus.inProgress) {
      throw StateError('Only in-progress entries can be incremented');
    }
    return switch (type) {
      MediaType.manga => copyWith(volume: (volume ?? 0) + 1),
      MediaType.series => copyWith(episode: (episode ?? 0) + 1),
      _ => throw StateError('Only manga and series can be incremented'),
    };
  }

  /// First episode of the next season. Throws [StateError] unless a series.
  Entry nextSeason() {
    if (type != MediaType.series) {
      throw StateError('Only series have seasons');
    }
    return copyWith(season: (season ?? 0) + 1, episode: 1);
  }

  /// Where the user stopped, e.g. `Vol. 54`, `S2 E5`, `p. 212`, `1:12`;
  /// `null` when there is nothing to show.
  String? get stopPointLabel {
    if (status != EntryStatus.inProgress) return null;
    return switch (type) {
      MediaType.manga => volume == null ? null : 'Vol. $volume',
      MediaType.series =>
        season == null || episode == null ? null : 'S$season E$episode',
      MediaType.book => page == null ? null : 'p. $page',
      MediaType.film => minute == null ? null : formatMinute(minute!),
    };
  }

  /// The volumes still to buy, e.g. `To buy: 3, 7, 12`; `null` when none.
  String? get toBuyLabel =>
      missingVolumes.isEmpty ? null : 'To buy: ${missingVolumes.join(', ')}';

  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.id == id &&
      other.type == type &&
      other.title == title &&
      other.status == status &&
      other.volume == volume &&
      other.season == season &&
      other.episode == episode &&
      other.page == page &&
      other.minute == minute &&
      other.note == note &&
      _sameVolumes(other.missingVolumes, missingVolumes) &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    title,
    status,
    volume,
    season,
    episode,
    page,
    minute,
    note,
    Object.hashAll(missingVolumes),
    createdAt,
    updatedAt,
  );
}

bool _sameVolumes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Formats minutes as `h:mm`, e.g. 72 → `1:12`.
String formatMinute(int minutes) =>
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
