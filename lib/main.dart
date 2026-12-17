import 'bootstrap.dart';
import 'core/config/flavor_config.dart';

/// Default entry point (`flutter run`): dev flavor.
void main() => bootstrap(const FlavorConfig.dev());
