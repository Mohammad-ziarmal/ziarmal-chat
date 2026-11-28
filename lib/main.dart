// Ziarmal Chat — WhatsApp-like chat app for Helmand University students.
// Owner / creator / admin: Mohammad Ziarmal, Helmand University,
// Faculty of Education, Biology.
//
// Phase 1 scaffold: Supabase wiring, auth, text chat. Media (voice,
// video, PDF, photo) and groups land in Phases 3-4; see
// hidden_files/PLAN.md in the goal workspace.
//
// No secret is ever written in this code: SUPABASE_URL and
// SUPABASE_ANON_KEY come from --dart-define (GitHub Secrets in CI).
// Without them the app opens on the login screen and explains that
// the backend is not connected yet — it never crashes.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/auth_screen.dart';
import 'screens/chats_screen.dart';
import 'screens/language_screen.dart';
import 'services/store.dart';
import 'theme.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Backend is required for chat (unlike the library app, there is no
  // bundled data to fall back to). A missing or wrong key must still
  // never crash the app: the login screen explains the problem.
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
    } catch (_) {
      // Not configured: auth screen shows the setup hint.
    }
  }

  final prefs = await SharedPreferences.getInstance();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(prefs),
      child: const ZiarmalChatApp(),
    ),
  );
}

class ZiarmalChatApp extends StatelessWidget {
  const ZiarmalChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'Ziarmal Chat',
      debugShowCheckedModeBanner: false,
      locale: state.isPashto ? const Locale('ps') : const Locale('en'),
      supportedLocales: const [Locale('ps'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: state.themeMode,
      // Phase 3: the language picker comes BEFORE account
      // creation. Until the user has picked a language once, the
      // app opens on the picker; afterwards it goes straight to
      // the account screen (or the chat list when logged in).
      home: !state.languageChosen
          ? const LanguageScreen()
          : state.isLoggedIn
              ? const ChatsScreen()
              : const AuthScreen(),
    );
  }
}
