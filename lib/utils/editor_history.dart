class EditorSnapshot {
  const EditorSnapshot({
    required this.text,
    required this.selectionBase,
    required this.selectionExtent,
  });

  final String text;
  final int selectionBase;
  final int selectionExtent;

  bool sameContent(EditorSnapshot other) {
    return text == other.text &&
        selectionBase == other.selectionBase &&
        selectionExtent == other.selectionExtent;
  }
}

class EditorHistory {
  EditorHistory({this.maxEntries = 100});

  final int maxEntries;
  final List<EditorSnapshot> _undo = [];
  final List<EditorSnapshot> _redo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;
  int get redoCount => _redo.length;

  void record(EditorSnapshot snapshot) {
    if (_undo.isNotEmpty && _undo.last.sameContent(snapshot)) return;
    _undo.add(snapshot);
    if (_undo.length > maxEntries) _undo.removeAt(0);
    _redo.clear();
  }

  EditorSnapshot? undo(EditorSnapshot current) {
    if (_undo.isEmpty) return null;
    _redo.add(current);
    return _undo.removeLast();
  }

  EditorSnapshot? redo(EditorSnapshot current) {
    if (_redo.isEmpty) return null;
    _undo.add(current);
    return _redo.removeLast();
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}
