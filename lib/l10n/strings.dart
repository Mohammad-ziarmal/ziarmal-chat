// Simple Pashto / English strings for Ziarmal Chat.
// Same hand-rolled pattern as the library app: no generated l10n
// files, so the project stays small and buildable without extra
// tooling. Pashto is the default language; English is second.
// The language picker comes BEFORE account creation (Phase 3):
// the first screen after splash offers پښتو / English.
//
// Money rule: the ONLY money mention anywhere is the single
// English word "FREE" as a small badge — no Pashto money wording.
// Internet honesty: sending a message to another person needs
// internet, like WhatsApp; no string here claims otherwise.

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
    'appSubtitle': 'د ټولو لپاره — پیغامونه، غږ، ویډیو او PDF',
    'appCreator': 'اپلیکیشن جوړونکی: محمد زیارمل',
    'tagline': 'د ټولو لپاره! پیغام، غږ، ویډیو او ګروپونه په یوه ځای کې',
    'freeBadge': 'FREE',
    'chooseLanguage': 'ژبه وټاکئ',
    'languageSubtitle': 'لومړی ژبه وټاکئ، بیا اکاونټ جوړ کړئ.',
    'pashto': 'پښتو',
    'english': 'English',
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
    'version': 'نسخه 0.1.0+4',
    'settings': 'تنظیمات',
    // Build 5 — Status + open groups + optional student info.
    'status': 'وضعیت',
    'myStatus': 'زما وضعیت',
    'addStatus': 'وضعیت اضافه کړه',
    'textStatus': 'متن وضعیت',
    'photoStatus': 'انځور وضعیت',
    'statusHint': 'خپل وضعیت ولیکه…',
    'statusPosted': 'وضعیت خپور شو.',
    'statusNotReady':
        'وضعیت لا فعال نه دی — ادمین دې یې فعال کړي.',
    'deleteStatus': 'وضعیت ړنګ کړه',
    'statusDeleted': 'وضعیت ړنګ شو.',
    'noStatuses': 'تر اوسه هېڅ وضعیت نشته.',
    'createGroup': 'نوی ګروپ جوړ کړه',
    'groupName': 'د ګروپ نوم',
    'groupNameHint': 'نوم ولیکه…',
    'addMembers': 'غړي وټاکه',
    'groupCreated': 'ګروپ جوړ شو.',
    'fillGroupName': 'لومړی د ګروپ نوم ولیکه.',
    'skip': 'پریږده',
    'optional': '(اختیاري)',
    'skipStudentInfo':
        'که محصل نه یې، دا برخې پریږده — اکاونټ بې له دې هم جوړېږي.',
    'departmentGroup': 'د څانګې ګروپ',
    'suggestedGroups': 'وړاندیز شوي ګروپونه',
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
    'groupComingSoon': 'ګروپونه په څلورم پړاو کې راځي.',
    'sendFailed': 'پیغام ونه لېږل شو — انټرنېټ وګوره.',
    'deletedMessage': 'دا پیغام ړنګ شو.',
    'today': 'نن',
    'yesterday': 'پرون',
    'about': 'په اړه',
    'aboutText':
        'زیارمل چیټ د ټولو لپاره جوړ شوی دی، تر څو یو بل سره په اسانۍ خبرې وکړي — متن، غږ، ویډیو او PDF. جوړونکی: محمد زیارمل.',
    'call': 'زنګ',
    // Phase 3 — media messages.
    'attachPhoto': 'انځور',
    'attachVideo': 'ویډیو',
    'attachPdf': 'PDF سند',
    'takePhoto': 'عکس واخله',
    'pickFromGallery': 'له ګالري څخه وټاکه',
    'recordVoice': 'غږ ثبت کړه',
    'stopAndSend': 'ودروه او ولېږه',
    'cancelRecording': 'لغوه کړه',
    'recording': 'ثبت کېږي…',
    'saveToGallery': 'ګالري ته خوندي کړه',
    'savedToGallery': 'ګالري ته خوندي شو.',
    'saveFailed': 'خوندي نه شو — بیا هڅه وکړه.',
    'tooLargeVideo':
        'ویډیو ډېره لویه ده — تر ۱۰ میګابایټه پورې واستوه (لنډه ویډیو وټاکه).',
    'tooLargePdf': 'PDF ډېر لوی دی — تر ۱۰ میګابایټه پورې واستوه.',
    'tooLargePhoto': 'انځور ډېر لوی دی — تر ۵ میګابایټه پورې واستوه.',
    'downloadFailed': 'ډاونلوډ ونه شو — انټرنېټ وګوره.',
    'sendingMedia': 'لېږل کېږي…',
    'tapToPlay': 'د پلی کولو لپاره ټک کړه',
    'openFile': 'پرانیزه',
    'voiceTooLong': 'غږیز پیغام ډېر اوږد شو (تر ۵ دقیقو پورې).',
    'micDenied': 'مایکروفون ته اجازه ورکړه، بیا غږ ثبت کړه.',
    'compressingVideo': 'ویډیو چمتو کېږي…',
  };

  static const Map<String, String> en = {
    'appTitle': 'Ziarmal Chat',
    'appSubtitle': 'For everyone — messages, voice, video and PDF',
    'appCreator': 'App Creator: Mohammad Ziarmal',
    'tagline': 'For everyone! Messages, voice, video and groups in one place',
    'freeBadge': 'FREE',
    'chooseLanguage': 'Choose your language',
    'languageSubtitle': 'First choose a language, then create your account.',
    'pashto': 'پښتو',
    'english': 'English',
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
    'version': 'Version 0.1.0+4',
    'settings': 'Settings',
    // Build 5 — Status + open groups + optional student info.
    'status': 'Status',
    'myStatus': 'My status',
    'addStatus': 'Add status',
    'textStatus': 'Text status',
    'photoStatus': 'Photo status',
    'statusHint': 'Write your status…',
    'statusPosted': 'Status posted.',
    'statusNotReady':
        'Status is not active yet — the admin must enable it.',
    'deleteStatus': 'Delete status',
    'statusDeleted': 'Status deleted.',
    'noStatuses': 'No statuses yet.',
    'createGroup': 'Create new group',
    'groupName': 'Group name',
    'groupNameHint': 'Type a name…',
    'addMembers': 'Choose members',
    'groupCreated': 'Group created.',
    'fillGroupName': 'First type the group name.',
    'skip': 'Skip',
    'optional': '(optional)',
    'skipStudentInfo':
        'If you are not a student, skip these — the account works without them.',
    'departmentGroup': 'Department group',
    'suggestedGroups': 'Suggested groups',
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
    'groupComingSoon': 'Groups arrive in Phase 4.',
    'sendFailed': 'Message was not sent — check internet.',
    'deletedMessage': 'This message was deleted.',
    'today': 'Today',
    'yesterday': 'Yesterday',
    'about': 'About',
    'aboutText':
        'Ziarmal Chat is built for everyone, so people can talk to each other easily — text, voice, video and PDF. Creator: Mohammad Ziarmal.',
    'call': 'Call',
    // Phase 3 — media messages.
    'attachPhoto': 'Photo',
    'attachVideo': 'Video',
    'attachPdf': 'PDF document',
    'takePhoto': 'Take a photo',
    'pickFromGallery': 'Choose from gallery',
    'recordVoice': 'Record voice',
    'stopAndSend': 'Stop and send',
    'cancelRecording': 'Cancel',
    'recording': 'Recording…',
    'saveToGallery': 'Save to gallery',
    'savedToGallery': 'Saved to gallery.',
    'saveFailed': 'Could not save — try again.',
    'tooLargeVideo':
        'Video is too large — send up to 10 MB (choose a shorter video).',
    'tooLargePdf': 'PDF is too large — send up to 10 MB.',
    'tooLargePhoto': 'Photo is too large — send up to 5 MB.',
    'downloadFailed': 'Download failed — check internet.',
    'sendingMedia': 'Sending…',
    'tapToPlay': 'Tap to play',
    'openFile': 'Open',
    'voiceTooLong': 'Voice message is too long (up to 5 minutes).',
    'micDenied': 'Allow the microphone, then record voice.',
    'compressingVideo': 'Preparing video…',
  };
}
