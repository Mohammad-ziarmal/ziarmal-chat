// Language screen — the FIRST screen after splash (Phase 3).
// The user picks پښتو or English BEFORE creating an account;
// the choice is saved, so the picker shows only once.
// Creator photo, tagline «د ټولو لپاره» and the small FREE badge
// are all on this screen, like design video v2.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../services/store.dart';
import '../theme.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              // Creator photo in an amber ring.
              Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: const CircleAvatar(
                    radius: 56,
                    backgroundImage:
                        AssetImage('assets/images/creator-photo.jpg'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'زیارمل چیټ',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ziarmal Chat',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              // The ONLY money mention anywhere: the small FREE badge.
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'FREE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'د ټولو لپاره! پیغام، غږ، ویډیو او ګروپونه په یوه ځای کې',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'For everyone! Messages, voice, video and groups in one place',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const Spacer(),
              Text(
                tr(context, 'chooseLanguage'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                tr(context, 'languageSubtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () =>
                    context.read<AppState>().chooseLanguage(true),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text('پښتو', style: TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    context.read<AppState>().chooseLanguage(false),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text('English', style: TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr(context, 'appCreator'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
