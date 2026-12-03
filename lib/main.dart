import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'screens/home_screen.dart';
import 'services/ai_service.dart';
import 'theme/omori_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  try {
    await AiService.restoreApiKey();
  } catch (_) {
    debugPrint('Unable to load the saved Gemini API key.');
  }
  runApp(const ReincarnatedAsParentsApp());
}

class ReincarnatedAsParentsApp extends StatelessWidget {
  const ReincarnatedAsParentsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Time I Got Reincarnated As My Parents',
      debugShowCheckedModeBanner: false,
      theme: OmoriTheme.build(),
      home: const HomeScreen(),
    );
  }
}
