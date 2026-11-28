import 'package:flutter/widgets.dart';

import 'core/default_calendarium_core.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final core = DefaultCalendariumCore.create();
  await core.initialize();
  runApp(const _CoreBootstrapShell());
}

class _CoreBootstrapShell extends StatelessWidget {
  const _CoreBootstrapShell();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Text('Calendarium Core Ready'),
      ),
    );
  }
}
