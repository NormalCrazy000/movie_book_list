import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/app/composition_root.dart';

/// Entry point: wires the app and starts it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await buildApp());
}
