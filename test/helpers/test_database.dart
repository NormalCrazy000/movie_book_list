import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:unfinished/data/app_database.dart';

/// An in-memory database whose streams close synchronously, so widget tests
/// do not leave timers pending.
AppDatabase testDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);
