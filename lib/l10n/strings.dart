// Simple Pashto / English strings for Ziarmal Chat.
// Same hand-rolled pattern as the library app: no generated l10n
// files, so the project stays small and buildable without extra
// tooling. Pashto is the default language; English is second.

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/store.dart';

/// Translate [key] using the current language from [AppState].
String tr(BuildContext context, String key) {
  final ps = context.watch<AppState>().isPashto;
  return Strings.t(key, ps);
}

extension AppStateContext on BuildContext {
  /// Current language flag, watched so the widget rebuilds on change.
  bool watchAppStateIsPashto() => watch<AppState>().isPashto;
}

class Strings {
  static String t(String key, bool isPashto) {
    final map = isPashto ? ps : en;
    return map[key] ?? ps[key] ?? key;
  }

  static const Map<String, String> ps = {
    'appTitle': 'زیارمل چیټ',
    'appSubtitle': 'د محصلینو لپاره — پیغامونه، غږ، ویډیو او PDF',
    'appCreator': 'اپلیکیشن جوړونکی: محمد زیارمل',
    'chats': 'چیټونه',
    'newChat': 'نوی چیټ',
    'newGroup': 'نوی ګروپ',
    'searchHint': 'نوم یا پیغام وپلټئ…',
    'noChats': 'تر اوسه هېڅ چیټ نشته — لاندې + ټک کړئ او خبرې پیل کړئ.',
    'noMessages': 'تر اوسه هېڅ پیغام نشته.',
    'typeMessage': 'پیغام ولیکه…',
    'send': 'ولېږه',
    'online': 'آنلاین',
    'offline': 'آفلاین',
    'members': 'غړي',
    'login': 'ننوتل',
    'register': 'اکاونټ جوړ کړه',
    'registerTitle': 'نوی اکاونټ جوړ کړه',
    'loginTitle': 'خپل اکاونټ ته ننوځه',
    'displayName': 'نوم',
    'phone': 'د تلیفون شمېره',
    'email': 'ایمیل',
    'password': 'پاسورډ',
    'faculty': 'پوهنځی',
    'department': 'څانګه',
    'choosePhoto': 'عکس وټاکه',
    'createAccount': 'اکاونټ جوړ کړه',
    'haveAccount': 'اکاونټ لرې؟ ننوځه',
    'noAccount': 'اکاونټ نه لرې؟ جوړ یې کړه',
    'fillAll': 'ټولې برخې ډکې کړې.',
    'authFailed': 'ننوتل ونه شول — ایمیل او پاسورډ وګوره.',
    'confirmEmail':
        'اکاونټ جوړ شو — لومړی خپل ایمیل وګوره او تایید یې کړه، بیا ننوځه.',
    'registerFailed': 'اکاونټ جوړ نه شو — انټرنېټ او معلومات وګوره.',
    'notConfigured': 'بیکینډ لا نه دی وصل شوی — لومړی دې ادمین یې وصل کړي.',
    'profile': 'پروفایل',
    'creator': 'جوړونکی',
    'creatorName': 'محمد زیارمل',
    'creatorRole': 'د زیارمل چیټ جوړونکی — هلمند پوهنتون',
    'creatorFaculty': 'ښوونه او روزنه، بیولوژي څانګه',
    'version': 'نسخه 0.1.0+1',
    'settings': 'تنظیمات',
    'language': 'ژبه',
    'theme': 'بڼه',
    'light': 'روښانه',
    'dark': 'تیاره',
    'system': 'د سیسټم له مخې',
    'logout': 'وتل',
    'voiceMessage': 'غږیز پیغام',
    'videoMessage': 'ویډیو',
    'pdfMessage': 'PDF سند',
    'photoMessage': 'انځور',
    'mediaComingSoon': 'غږ، ویډیو او PDF په درېیم پړاو کې راځي.',
    'groupComingSoon': 'ګروپونه په څلورم پړاو کې راځي.',
    'sendFailed': 'پیغام ونه لېږل شو — انټرنېټ وګوره.',
    'deletedMessage': 'دا پیغام ړنګ شو.',
    'today': 'نن',
    'yesterday': 'پرون',
    'about': 'په اړه',
    'aboutText':
        'زیارمل چیټ د هلمند پوهنتون د محصلینو لپاره جوړ شوی دی، تر څو یو بل سره په اسانۍ خبرې وکړي — متن، غږ، ویډیو او PDF. جوړونکی: محمد زیارمل.',
    'call': 'زنګ',
  };

  static const Map<String, String> en = {
    'appTitle': 'Ziarmal Chat',
    'appSubtitle': 'For students — messages, voice, video and PDF',
    'appCreator': 'App Creator: Mohammad Ziarmal',
    'chats': 'Chats',
    'newChat': 'New chat',
    'newGroup': 'New group',
    'searchHint': 'Search name or message…',
    'noChats': 'No chats yet — tap + below and start talking.',
    'noMessages': 'No messages yet.',
    'typeMessage': 'Type a message…',
    'send': 'Send',
    'online': 'Online',
    'offline': 'Offline',
    'members': 'members',
    'login': 'Log in',
    'register': 'Create account',
    'registerTitle': 'Create a new account',
    'loginTitle': 'Log in to your account',
    'displayName': 'Name',
    'phone': 'Phone number',
    'email': 'Email',
    'password': 'Password',
    'faculty': 'Faculty',
    'department': 'Department',
    'choosePhoto': 'Choose a photo',
    'createAccount': 'Create account',
    'haveAccount': 'Have an account? Log in',
    'noAccount': 'No account? Create one',
    'fillAll': 'Please fill in all fields.',
    'authFailed': 'Login failed — check email and password.',
    'confirmEmail':
        'Account created — first confirm it from your email, then log in.',
    'registerFailed': 'Account could not be created — check internet and details.',
    'notConfigured': 'Backend is not connected yet — the admin must connect it first.',
    'profile': 'Profile',
    'creator': 'Creator',
    'creatorName': 'Mohammad Ziarmal',
    'creatorRole': 'Creator of Ziarmal Chat — Helmand University',
    'creatorFaculty': 'Education, Biology Department',
    'version': 'Version 0.1.0+1',
    'settings': 'Settings',
    'language': 'Language',
    'theme': 'Theme',
    'light': 'Light',
    'dark': 'Dark',
    'system': 'System',
    'logout': 'Log out',
    'voiceMessage': 'Voice message',
    'videoMessage': 'Video',
    'pdfMessage': 'PDF document',
    'photoMessage': 'Photo',
    'mediaComingSoon': 'Voice, video and PDF arrive in Phase 3.',
    'groupComingSoon': 'Groups arrive in Phase 4.',
    'sendFailed': 'Message was not sent — check internet.',
    'deletedMessage': 'This message was deleted.',
    'today': 'Today',
    'yesterday': 'Yesterday',
    'about': 'About',
    'aboutText':
        'Ziarmal Chat is built for Helmand University students so they can talk to each other easily — text, voice, video and PDF. Creator: Mohammad Ziarmal.',
    'call': 'Call',
  };
}
