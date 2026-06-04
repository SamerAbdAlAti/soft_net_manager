import 'dart:async';

/// Global broadcast stream that write-cubits fire after any successful mutation.
/// Aggregate-view cubits (Dashboard, Reports) listen to this and reload.
class DataChangedNotifier {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() {
    if (!_controller.isClosed) _controller.add(null);
  }

  void dispose() => _controller.close();
}
