import 'package:docker_copilot_app/utils/editor_history.dart';
import 'package:flutter_test/flutter_test.dart';

EditorSnapshot snapshot(String text, [int? offset]) {
  return EditorSnapshot(
    text: text,
    selectionBase: offset ?? text.length,
    selectionExtent: offset ?? text.length,
  );
}

void main() {
  test('undo and redo move through recorded snapshots', () {
    final history = EditorHistory()
      ..record(snapshot('a'))
      ..record(snapshot('ab'));

    expect(history.canUndo, isTrue);
    expect(history.undo(snapshot('abc'))?.text, 'ab');
    expect(history.undo(snapshot('ab'))?.text, 'a');
    expect(history.canUndo, isFalse);
    expect(history.redo(snapshot('a'))?.text, 'ab');
    expect(history.redo(snapshot('ab'))?.text, 'abc');
  });

  test('a new edit clears redo history', () {
    final history = EditorHistory()..record(snapshot('a'));
    history.undo(snapshot('ab'));

    expect(history.canRedo, isTrue);
    history.record(snapshot('a2'));
    expect(history.canRedo, isFalse);
  });

  test('identical snapshots are not recorded twice', () {
    final history = EditorHistory()
      ..record(snapshot('same'))
      ..record(snapshot('same'));

    expect(history.undoCount, 1);
  });

  test('old entries are evicted at the limit', () {
    final history = EditorHistory(maxEntries: 2)
      ..record(snapshot('a'))
      ..record(snapshot('b'))
      ..record(snapshot('c'));

    expect(history.undoCount, 2);
    expect(history.undo(snapshot('d'))?.text, 'c');
    expect(history.undo(snapshot('c'))?.text, 'b');
    expect(history.canUndo, isFalse);
  });
}
