import 'dart:async';
import 'dart:collection';

/// Limits how many async tasks run at once, so we never fire every network
/// request simultaneously (which saturates the radio and stalls the UI).
class Semaphore {
  Semaphore(this.maxConcurrent) : assert(maxConcurrent > 0);

  final int maxConcurrent;
  int _running = 0;
  final Queue<Completer<void>> _waiters = Queue();

  Future<T> run<T>(Future<T> Function() task) async {
    await _acquire();
    try {
      return await task();
    } finally {
      _release();
    }
  }

  Future<void> _acquire() {
    if (_running < maxConcurrent) {
      _running++;
      return Future.value();
    }
    final c = Completer<void>();
    _waiters.add(c);
    return c.future;
  }

  void _release() {
    if (_waiters.isNotEmpty) {
      _waiters.removeFirst().complete(); // slot handed over directly
    } else {
      _running--;
    }
  }
}
