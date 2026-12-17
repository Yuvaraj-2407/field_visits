import 'bootstrap.dart';
import 'core/config/flavor_config.dart';

/// flutter run -t lib/main_dev.dart
void main() => bootstrap(const FlavorConfig.dev());
