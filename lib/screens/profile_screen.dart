// Profile screen — my own profile, the creator card, settings
// (language, theme) and log out.
// Creator: Mohammad Ziarmal — photo, phone, email. His photo is
// bundled at assets/images/creator-photo.jpg (the same photo used
// in the library app's creator page; face untouched).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../services/store.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _creatorPhone = '0700979657';
  static const _creatorPhoneIntl = '+93700979657';
  static const _creatorEmail = 'ziarmalsahabmohammadullah@gmail.com';

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: _creatorPhoneIntl);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _mail() async {
    final uri = Uri(scheme: 'mailto', path: _creatorEmail);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.profile;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'profile'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (profile != null) ...[
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundImage: profile.avatarUrl != null
                    ? NetworkImage(profile.avatarUrl!)
                    : null,
                child: profile.avatarUrl == null
                    ? Text(profile.initial,
                        style: const TextStyle(fontSize: 32))
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              profile.displayName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (profile.department != null)
              Text(
                '${profile.faculty ?? ''} — ${profile.department}',
                textAlign: TextAlign.center,
              ),
            if (profile.phone != null)
              Text(profile.phone!, textAlign: TextAlign.center),
            const Divider(height: 32),
          ],
          Text(
            tr(context, 'creator'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 48,
                    backgroundImage:
                        AssetImage('assets/images/creator-photo.jpg'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(context, 'creatorName'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(tr(context, 'creatorRole')),
                  Text(tr(context, 'creatorFaculty')),
                  const SizedBox(height: 8),
                  Text(tr(context, 'appCreator')),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _call,
                        icon: const Icon(Icons.call),
                        label: Text(tr(context, 'call')),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _mail,
                        icon: const Icon(Icons.email),
                        label: Text(tr(context, 'email')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 32),
          Text(
            tr(context, 'settings'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ListTile(
            title: Text(tr(context, 'language')),
            trailing: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('پښتو')),
                ButtonSegment(value: false, label: Text('English')),
              ],
              selected: {state.isPashto},
              onSelectionChanged: (s) => state.setPashto(s.first),
            ),
          ),
          ListTile(
            title: Text(tr(context, 'theme')),
            trailing: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                    value: ThemeMode.light, label: Text(tr(context, 'light'))),
                ButtonSegment(
                    value: ThemeMode.dark, label: Text(tr(context, 'dark'))),
                ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(tr(context, 'system'))),
              ],
              selected: {state.themeMode},
              onSelectionChanged: (s) => state.setThemeMode(s.first),
            ),
          ),
          const SizedBox(height: 8),
          Text(tr(context, 'aboutText')),
          const SizedBox(height: 16),
          Text(tr(context, 'version')),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await state.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout),
            label: Text(tr(context, 'logout')),
          ),
        ],
      ),
    );
  }
}
