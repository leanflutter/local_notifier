import 'package:flutter/widgets.dart';
import 'package:local_notifier/local_notifier.dart';

import 'pages/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await localNotifier.setup(appName: 'local_notifier_example');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'local_notifier example',
      color: const Color(0xff315ad4),
      debugShowCheckedModeBanner: false,
      builder: (context, _) => const DefaultTextStyle(
        style: TextStyle(fontSize: 14, height: 1.4, color: Color(0xff202632)),
        child: HomePage(),
      ),
    );
  }
}
