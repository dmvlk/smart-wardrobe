import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/wardrobe_repository.dart';
import 'ui/app_style.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await WardrobeRepository.open();
  runApp(
    ChangeNotifierProvider.value(value: repo, child: const WardrobeApp()),
  );
}

class WardrobeApp extends StatelessWidget {
  const WardrobeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Умный гардероб',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: kAccent).copyWith(
          primary: kAccent,
          onPrimary: Colors.white,
          surface: Colors.white,
          surfaceTint: Colors.transparent,
        ),
      ),
      home: const HomeShell(),
    );
  }
}
