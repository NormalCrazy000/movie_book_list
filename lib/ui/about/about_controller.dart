import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/application/get_system_info.dart';

/// State of the *About* screen.
sealed class AboutState {
  const AboutState();
}

/// The info is being loaded.
final class AboutLoading extends AboutState {
  /// Creates the loading state.
  const AboutLoading();
}

/// The info was loaded.
final class AboutLoaded extends AboutState {
  /// Creates the loaded state with [info].
  const AboutLoaded(this.info);

  /// What to show.
  final SystemInfo info;
}

/// The info could not be loaded.
final class AboutFailed extends AboutState {
  /// Creates the failed state.
  const AboutFailed();
}

/// Loads the system info for the *About* screen (ADR 0006).
final class AboutController extends ChangeNotifier {
  /// Creates the controller from the use case it needs.
  AboutController(this._getSystemInfo);

  final GetSystemInfo _getSystemInfo;
  AboutState _state = const AboutLoading();

  /// The current state.
  AboutState get state => _state;

  /// Loads the info; never throws, failures become [AboutFailed].
  Future<void> load() async {
    try {
      _state = AboutLoaded(await _getSystemInfo());
    } on Object {
      _state = const AboutFailed();
    }
    notifyListeners();
  }
}
