// How long to wait between automatic retries.
// After the n-th failed attempt the wait is baseDelay x 2^(n-1), at most
// maxDelay: 2, 4, 8, 16, 30, 30 ... seconds with the defaults. After
// maxAutoAttempts attempts only the manual "Retry now" button tries again.
class RetryPolicy {
  final Duration baseDelay;
  final Duration maxDelay;
  final Duration debounce; // short pause so a burst of saves is sent together
  final int maxAutoAttempts;

  const RetryPolicy({
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 30),
    this.debounce = const Duration(milliseconds: 300),
    this.maxAutoAttempts = 5,
  });

  Duration delayFor(int failedAttempts) {
    var shift = failedAttempts - 1;
    if (shift < 0) shift = 0;
    if (shift > 20) shift = 20;
    final ms = baseDelay.inMilliseconds * (1 << shift);
    return Duration(
      milliseconds: ms > maxDelay.inMilliseconds ? maxDelay.inMilliseconds : ms,
    );
  }
}
