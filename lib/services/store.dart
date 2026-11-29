// App state: language (Pashto RTL / English LTR), theme, and the
// signed-in Supabase user + their profile. Language and theme are
// stored on the phone with shared_preferences; the session lives in
// Supabase Auth and survives app restarts.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'chat_service.dart';

class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _isPashto = _prefs.getBool('isPashto') ?? true;
    _languageChosen = _prefs.getBool('languageChosen') ?? false;
    final theme = _prefs.getString('themeMode') ?? 'system';
    _themeMode = switch (theme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _profile = null;
    _mutedChatIds =
        _prefs.getStringList('mutedChats')?.toSet() ?? <String>{};
    _pinnedChatIds =
        _prefs.getStringList('pinnedChats')?.toSet() ?? <String>{};
    // If a session already exists, load the profile in the
    // background; the chat list opens meanwhile.
    if (isLoggedIn) {
      _loadProfile();
    }
  }

  final SharedPreferences _prefs;

  bool _isPashto = true;
  bool get isPashto => _isPashto;

  /// True once the user has picked a language on the first screen
  /// (Phase 3: the picker comes BEFORE account creation). Until
  /// then the app opens on the language screen, not the login.
  bool _languageChosen = false;
  bool get languageChosen => _languageChosen;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Profile? _profile;
  Profile? get profile => _profile;

  /// Muted chats (Build 5 review pass). Stored only on this
  /// phone (SharedPreferences) — muting silences the chat here
  /// (muted icon on the card); there are no push notifications
  /// yet, so nothing else changes.
  Set<String> _mutedChatIds = {};
  Set<String> get mutedChatIds => _mutedChatIds;
  bool isMuted(String chatId) => _mutedChatIds.contains(chatId);

  Future<void> toggleMute(String chatId) async {
    if (_mutedChatIds.contains(chatId)) {
      _mutedChatIds.remove(chatId);
    } else {
      _mutedChatIds.add(chatId);
    }
    await _prefs.setStringList('mutedChats', _mutedChatIds.toList());
    notifyListeners();
  }

  /// Pinned chats (Build 5, my choice). Stored only on this
  /// phone; pinned chats sort to the top of the chat list with
  /// a pin icon.
  Set<String> _pinnedChatIds = {};
  bool isPinned(String chatId) => _pinnedChatIds.contains(chatId);

  Future<void> togglePin(String chatId) async {
    if (_pinnedChatIds.contains(chatId)) {
      _pinnedChatIds.remove(chatId);
    } else {
      _pinnedChatIds.add(chatId);
    }
    await _prefs.setStringList('pinnedChats', _pinnedChatIds.toList());
    notifyListeners();
  }

  /// Supabase Auth session. Null when the backend is not
  /// configured (no dart-define keys) or the user logged out.
  bool get isLoggedIn =>
      ChatService.isConfigured &&
      Supabase.instance.client.auth.currentUser != null;

  String? get userId => Supabase.instance.client.auth.currentUser?.id;

  Future<void> setPashto(bool value) async {
    _isPashto = value;
    await _prefs.setBool('isPashto', value);
    notifyListeners();
  }

  /// First-run language choice: sets the language AND remembers
  /// that the picker has been shown, so the app goes straight to
  /// the account screen next time.
  Future<void> chooseLanguage(bool isPashto) async {
    _isPashto = isPashto;
    _languageChosen = true;
    await _prefs.setBool('isPashto', isPashto);
    await _prefs.setBool('languageChosen', true);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setString(
      'themeMode',
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        _ => 'system',
      },
    );
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    try {
      final id = userId;
      if (id == null) return;
      _profile = await ChatService.fetchProfile(id);
      notifyListeners();
    } catch (_) {
      // Offline or profile missing: chats still open; the name
      // shows from the Auth user metadata as a fallback.
    }
  }

  /// Called after a successful register / login.
  Future<void> refreshProfile() async {
    await _loadProfile();
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Already signed out / offline: clear the local state anyway.
    }
    _profile = null;
    notifyListeners();
  }
}
