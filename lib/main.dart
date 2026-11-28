import 'package:flutter/widgets.dart';

import 'core/default_calendarium_core.dart';
import 'ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final core = DefaultCalendariumCore.create();
  final initResult = await core.initialize();
  runApp(
    CalendariumApp(
      core: core,
      initialFailure: initResult.failureOrNull,
    ),
  );
}
