/// Divides long work into slices, so that the app can draw in between. In a
/// browser there is no other thread for work on texts that are open here.
class Slices {
  /// [every] is after how many steps to look at the clock, which takes longer
  /// than a small step.
  Slices({this.every = 1});

  final int every;
  final _since = Stopwatch()..start();
  var _steps = 0;

  /// Counts a step. To be awaited if not null.
  Future<void>? next() {
    if (++_steps % every != 0 || _since.elapsedMilliseconds < 8) return null;
    return Future(_since.reset);
  }
}
