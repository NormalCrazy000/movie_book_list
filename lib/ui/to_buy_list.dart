import 'package:material_ui/material_ui.dart';
import 'package:unfinished/domain/entry.dart';

/// The *To buy* tab: one card per manga with volumes still to buy, each
/// volume a chip that marks it as bought after a confirmation.
class ToBuyList extends StatelessWidget {
  /// Creates the list of the manga in [stream].
  const ToBuyList({
    required this.stream,
    required this.onOpen,
    required this.onBought,
    super.key,
  });

  /// The manga with volumes to buy, in the order shown.
  final Stream<List<Entry>> stream;

  /// Called when the title of a manga is tapped.
  final ValueChanged<Entry> onOpen;

  /// Called with the manga and the volume once the user confirms it is bought.
  final void Function(Entry entry, int volume) onBought;

  Future<void> _confirm(BuildContext context, Entry e, int volume) async {
    final bought = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text('Mark Vol. $volume of ${e.title} as bought?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Bought'),
          ),
        ],
      ),
    );
    if (bought ?? false) onBought(e, volume);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Entry>>(
      stream: stream,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        if (entries == null) return const SizedBox.shrink();
        if (entries.isEmpty) {
          return const Center(child: Text('Nothing to buy.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            return Card(
              key: ValueKey(e.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    title: Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => onOpen(e),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final v in e.missingVolumes)
                          ActionChip(
                            label: Text('Vol. $v'),
                            onPressed: () => _confirm(context, e, v),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
