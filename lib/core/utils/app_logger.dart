import 'dart:developer' as dev;

class AppLogger {
  static void info(String message, {String tag = 'QuranicAcademy'}) {
    dev.log(message, name: tag, level: 800);
  }

  static void warn(
    String message, {
    String tag = 'QuranicAcademy',
    Object? error,
  }) {
    dev.log(message, name: tag, level: 900, error: error);
  }

  static void error(
    String message, {
    String tag = 'QuranicAcademy',
    Object? error,
    StackTrace? stackTrace,
  }) {
    dev.log(
      message,
      name: tag,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
