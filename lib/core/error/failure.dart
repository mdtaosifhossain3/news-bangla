/// Typed failures surfaced to the presentation layer instead of raw exceptions.
///
/// Every layer below presentation converts exceptions into one of these so the
/// UI can show a meaningful, localized message without knowing transport details.
sealed class Failure {
  const Failure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'ইন্টারনেট সংযোগ নেই']);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'সার্ভার সময়মতো সাড়া দেয়নি']);
}

class HttpFailure extends Failure {
  const HttpFailure(this.statusCode)
    : super('সার্ভার অনুরোধ গ্রহণ করেনি ($statusCode)');
  final int statusCode;

  /// 5xx and 429 are worth retrying; 4xx (except 408/429) are not.
  bool get isTransient =>
      statusCode >= 500 || statusCode == 429 || statusCode == 408;
}

class ParseFailure extends Failure {
  const ParseFailure([super.message = 'ফিডটি পড়া যায়নি']);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'ডিভাইসের স্টোরেজে সমস্যা']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'অপ্রত্যাশিত সমস্যা হয়েছে']);
}
