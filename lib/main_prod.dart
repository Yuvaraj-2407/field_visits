import 'bootstrap.dart';
import 'core/config/flavor_config.dart';

/// flutter run -t lib/main_prod.dart --release
void main() => bootstrap(const FlavorConfig.prod());
