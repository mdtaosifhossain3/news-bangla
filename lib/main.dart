import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/app_info.dart';
import 'app/background/news_check_worker.dart';
import 'app/dependencies.dart';
import 'core/services/local_notifier.dart';
import 'core/utils/app_logger.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Log instead of crash on framework errors; show a calm fallback widget.
    FlutterError.onError = (details) {
      AppLogger.error('Flutter error', details.exception, details.stack);
      FlutterError.presentError(details);
    };
    ErrorWidget.builder = (details) => const Material(
      color: Colors.transparent,
      child: Center(child: Icon(Icons.error_outline, color: Colors.grey)),
    );

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await Future.wait([
      AppInfo.load(),
      LocalNotifier.init(),
      NewsCheckScheduler.initialize(),
    ]);
    await Dependencies.init();
    runApp(const NewsFluttApp());
  }, (error, stack) => AppLogger.error('Uncaught', error, stack));
}
