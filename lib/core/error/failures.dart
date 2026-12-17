import 'package:equatable/equatable.dart';

/// What the domain and presentation layers see when something goes wrong.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message);
}
