// Auth screen — register a new account or log in.
// Supabase Auth (email + password). After register the app writes
// the user's profile row (display name, phone, faculty,
// department, avatar) to public.profiles.
//
// NOTE: Supabase sends a confirmation email by default. For students
// to log in right after registering, "Auto Confirm" must be ON in
// Supabase Dashboard > Authentication > Providers > Email (the
// library admin account uses the same setting). If it is off, the
// screen tells the user to confirm from their email first.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/university.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/store.dart';
import 'chats_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = true;
  bool _busy = false;
  String? _error;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  String? _faculty;
  String? _department;
  XFile? _photo;

  List<String> get _departments {
    if (_faculty == null) return const [];
    // _faculty holds the name in the CURRENT language, so look it
    // up in the matching map (never index one list with the other).
    if (context.watchAppStateIsPashto()) {
      return University.departmentsPs[_faculty] ?? const [];
    }
    return University.departmentsEn[_faculty] ?? const [];
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked != null) setState(() => _photo = picked);
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text.trim();
    final name = _name.text.trim();
    if (email.isEmpty || password.isEmpty || (_isRegister && name.isEmpty)) {
      setState(() => _error = tr(context, 'fillAll'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      if (_isRegister) {
        final res = await client.auth.signUp(
          email: email,
          password: password,
          data: {'display_name': name},
        );
        final user = res.user;
        if (user == null) throw Exception('signUp returned no user');
        // Avatar upload (optional): <uid>/avatar.jpg in chat-media.
        String? avatarUrl;
        if (_photo != null) {
          final bytes = await File(_photo!.path).readAsBytes();
          await client.storage.from('chat-media').uploadBinary(
                '${user.id}/avatar.jpg',
                bytes,
                fileOptions: const FileOptions(upsert: true),
              );
          avatarUrl = client.storage
              .from('chat-media')
              .getPublicUrl('${user.id}/avatar.jpg');
        }
        await ChatService.upsertProfile(Profile(
          id: user.id,
          displayName: name,
          phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          avatarUrl: avatarUrl,
          faculty: _faculty,
          department: _department,
        ));
        // If email confirmation is ON, there is no session yet: the
        // user must confirm first, then log in. Detect it plainly.
        if (client.auth.currentSession == null) {
          if (!mounted) return;
          setState(() {
            _busy = false;
            _isRegister = false;
            _error = tr(context, 'confirmEmail');
          });
          return;
        }
      } else {
        await client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
      if (!mounted) return;
      await context.read<AppState>().refreshProfile();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ChatsScreen()),
      );
    } on AuthException {
      setState(() {
        _busy = false;
        _error = tr(context, _isRegister ? 'registerFailed' : 'authFailed');
      });
    } catch (_) {
      setState(() {
        _busy = false;
        _error = tr(context, _isRegister ? 'registerFailed' : 'authFailed');
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ps = context.watchAppStateIsPashto();
    final faculties =
        ps ? University.facultiesPs : University.facultiesEn;
    final configured = ChatService.isConfigured;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'appTitle'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Creator photo in an amber ring (same photo as the
            // design video and the language screen).
            Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Color(0xFFF9A825),
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  radius: 44,
                  backgroundImage:
                      AssetImage('assets/images/creator-photo.jpg'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(context, 'appSubtitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              tr(context, 'appCreator'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (!configured)
              Card(
                color: Colors.amber.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(tr(context, 'notConfigured')),
                ),
              ),
            if (_isRegister) ...[
              Center(
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: CircleAvatar(
                    radius: 44,
                    backgroundImage: _photo == null
                        ? null
                        : FileImage(File(_photo!.path)),
                    child: _photo == null
                        ? const Icon(Icons.camera_alt, size: 36)
                        : null,
                  ),
                ),
              ),
              TextButton(
                onPressed: _pickPhoto,
                child: Text(tr(context, 'choosePhoto')),
              ),
              TextField(
                controller: _name,
                decoration:
                    InputDecoration(labelText: tr(context, 'displayName')),
              ),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: tr(context, 'phone')),
              ),
              DropdownButtonFormField<String>(
                value: _faculty,
                decoration: InputDecoration(
                    labelText:
                        '${tr(context, 'faculty')} ${tr(context, 'optional')}'),
                items: [
                  for (final f in faculties)
                    DropdownMenuItem(value: f, child: Text(f)),
                ],
                onChanged: (v) => setState(() {
                  _faculty = v;
                  _department = null;
                }),
              ),
              DropdownButtonFormField<String>(
                value: _department,
                decoration: InputDecoration(
                    labelText:
                        '${tr(context, 'department')} ${tr(context, 'optional')}'),
                items: [
                  for (final d in _departments)
                    DropdownMenuItem(value: d, child: Text(d)),
                ],
                onChanged: (v) => setState(() => _department = v),
              ),
              // For everyone, not only students: faculty and
              // department are optional — the account works
              // without them. The skip button clears both.
              TextButton(
                onPressed: () => setState(() {
                  _faculty = null;
                  _department = null;
                }),
                child: Text(tr(context, 'skip')),
              ),
              Text(
                tr(context, 'skipStudentInfo'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: tr(context, 'email')),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration:
                  InputDecoration(labelText: tr(context, 'password')),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            FilledButton(
              onPressed: (_busy || !configured) ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, _isRegister ? 'createAccount' : 'login')),
            ),
            TextButton(
              onPressed: () => setState(() {
                _isRegister = !_isRegister;
                _error = null;
              }),
              child: Text(tr(
                  context, _isRegister ? 'haveAccount' : 'noAccount')),
            ),
          ],
        ),
      ),
    );
  }
}
