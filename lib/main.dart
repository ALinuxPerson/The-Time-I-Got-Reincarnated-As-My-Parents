import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'screens/home_screen.dart';
import 'theme/omori_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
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
