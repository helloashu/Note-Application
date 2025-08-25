import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import '../lib/note.dart';
import '../lib/note_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NoteDatabase', () {
    late NoteDatabase db;

    setUp(() async {
      // Use in-memory database for testing
      final memoryDb = await openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE notes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              content TEXT NOT NULL,
              timestamp TEXT NOT NULL
            )
          ''');
        },
      );
      NoteDatabase.setDatabaseInstance(memoryDb);
      db = NoteDatabase.instance;
    });

    tearDown(() async {
      await db.close();
    });

    test('CRUD operations', () async {
      final note = Note(
        title: 'Test',
        content: 'Content',
        timestamp: DateTime.now(),
      );
      final created = await db.create(note);
      expect(created.id, isNotNull);

      final fetched = await db.readNote(created.id!);
      expect(fetched?.title, 'Test');

      final updated = await db.update(created.copyWith(title: 'Updated'));
      expect(updated, 1);

      final allNotes = await db.readAllNotes();
      expect(allNotes.length, 1);
      expect(allNotes.first.title, 'Updated');

      final deleted = await db.delete(created.id!);
      expect(deleted, 1);
      final afterDelete = await db.readAllNotes();
      expect(afterDelete, isEmpty);
    });

    test('Sorting by title and date', () async {
      final now = DateTime.now();
      final noteA = await db.create(
        Note(
          title: 'A',
          content: 'A',
          timestamp: now.subtract(const Duration(days: 1)),
        ),
      );
      final noteB = await db.create(
        Note(title: 'B', content: 'B', timestamp: now),
      );

      final byTitleAsc = await db.readAllNotes(orderBy: 'title ASC');
      expect(byTitleAsc.first.title, 'A');
      expect(byTitleAsc.last.title, 'B');

      final byTitleDesc = await db.readAllNotes(orderBy: 'title DESC');
      expect(byTitleDesc.first.title, 'B');
      expect(byTitleDesc.last.title, 'A');

      final byDateAsc = await db.readAllNotes(orderBy: 'timestamp ASC');
      expect(byDateAsc.first.title, 'A');
      expect(byDateAsc.last.title, 'B');

      final byDateDesc = await db.readAllNotes(orderBy: 'timestamp DESC');
      expect(byDateDesc.first.title, 'B');
      expect(byDateDesc.last.title, 'A');
    });
  });
}
