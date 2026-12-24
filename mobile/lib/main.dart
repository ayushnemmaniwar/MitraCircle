import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/app_store.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _mockDataPreview = bool.fromEnvironment('MOCK_DATA_PREVIEW');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hasSupabase =
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

  if (hasSupabase) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
  }

  final store = AppStore(
    supabaseEnabled: hasSupabase,
    mockDataPreview: _mockDataPreview,
  );
  runApp(MitraCircleApp(store: store));
}

class MitraCircleApp extends StatelessWidget {
  final AppStore store;

  const MitraCircleApp({required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MitraCircle',
      debugShowCheckedModeBanner: false,
      theme: buildMitraTheme(),
      home: HomeShell(store: store),
    );
  }
}
