import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/app.dart';
import 'package:learnpoint_mobile/core/services/push_notification_service.dart';

export 'package:learnpoint_mobile/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationService.instance.initialize();
  runApp(const LearnPointApp());
}
