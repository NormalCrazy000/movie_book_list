import 'package:material_ui/material_ui.dart';
import 'package:unfinished/domain/entry.dart';

/// Icon shown for each [MediaType].
IconData iconFor(MediaType type) => switch (type) {
  MediaType.manga => Icons.auto_stories,
  MediaType.series => Icons.tv,
  MediaType.book => Icons.menu_book,
  MediaType.film => Icons.movie,
};

/// One row of a list: type icon, title, stop point, volumes to buy and, for
/// in-progress manga and series, a `+1` button.
class EntryTile extends StatelessWidget {
  /// Creates the row for [entry].
  const EntryTile({
    required this.entry,
    required this.onTap,
    this.onIncrement,
    super.key,
  });

  /// The entry shown.
  final Entry entry;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// Called by the `+1` button; the button is hidden when `null`.
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final label = entry.stopPointLabel;
    final note = entry.note;
    // The note of a to-start entry comes first, the volumes to buy below it;
    // each line is truncated on its own.
    final lines = [
      if (entry.status == EntryStatus.toStart && note != null) note,
      ?entry.toBuyLabel,
    ];
    return ListTile(
      leading: Icon(iconFor(entry.type)),
      title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: lines.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final line in lines)
                  Text(line, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
      isThreeLine: lines.length > 1,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) Text(label),
          if (onIncrement != null)
            TextButton(onPressed: onIncrement, child: const Text('+1')),
        ],
      ),
      onTap: onTap,
    );
  }
}
