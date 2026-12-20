import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:cash_flow/app/app.dart';
import 'package:cash_flow/core/logging/debug_log_service.dart';

void main() {
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }

  final logger = DebugLogService.instance;
  const mode = kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');
  logger.info('AppStart', 'CashFlow started (mode=$mode)');

  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    logger.error(
      'FlutterError',
      details.exceptionAsString(),
      details.exception,
      details.stack,
    );
    previousFlutterError?.call(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.error('PlatformError', error.toString(), error, stack);
    return false;
  };

  runApp(const CashFlowApp());
}
