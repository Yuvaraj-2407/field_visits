/// One business action. Presentation talks to use cases, never to
/// repositories or data sources directly.
abstract interface class UseCase<Output, Params> {
  Output call(Params params);
}

final class NoParams {
  const NoParams();
}
