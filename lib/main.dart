import 'package:material_ui/material_ui.dart';

void main() => runApp(const UnfinishedApp());

/// Placeholder root widget, replaced once the database is wired in.
class UnfinishedApp extends StatelessWidget {
  /// Creates the app.
  const UnfinishedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Unfinished',
      home: Scaffold(body: Center(child: Text('Unfinished'))),
    );
  }
}
