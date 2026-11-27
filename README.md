# Ziarmal Chat — WhatsApp-like chat app for Helmand University students

Owner / creator / admin: **Mohammad Ziarmal** (Helmand University,
Faculty of Education, Biology). Working title «زیارمل چیټ» (changeable).

Private chats + department groups. Text, voice, video, PDF and photo
messages over the internet — like WhatsApp, but with its own colours
(navy / teal / amber, **no WhatsApp green**). Pashto RTL default,
English LTR second.

## Stack (free only)

Flutter + Supabase, same project as the library app:
«Afghan Digital Library» (`brjiwhxxifbgsbelqxqp`). No paid service.

## Phases (see `../hidden_files/PLAN.md`)

1. **Foundation** (this scaffold) — plan + `chat-migration.sql` +
   Flutter app with auth + text chat in code. Nothing deployed.
2. Text chat — repo, migration run, first APK, live 1-to-1 text.
3. Media — voice, photo, video (short + compressed), PDF.
4. Groups — department groups + custom groups.
5. Presence & push notifications (FCM, separate free project).
6. Admin controls — mute/ban, delete messages, manage groups.
7. Release — permanent keystore, rolling `latest` release, one link.

## Build (Phase 2+)

```sh
flutter pub get
flutter build apk --release \
  --target-platform android-arm,android-arm64 \
  --dart-define=SUPABASE_URL=https://brjiwhxxifbgsbelqxqp.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<from GitHub Secrets, never in code>
```

In CI the keys come from repository Secrets (see
`.github/workflows/build-apk.yml`). The app builds without them too —
it opens on the login screen and explains the backend is not connected.

## Database

`../hidden_files/chat-migration.sql` — run it in the Supabase
dashboard SQL editor (NOT via the REST API). It creates only new
tables (`profiles`, `chats`, `messages`, `chat_members`), the
`chat-media` storage bucket, RLS policies and Realtime for `messages`.
Safe to run twice. Verify with the `SELECT`s at the end of the file.

## Free-tier limits that shape the app

- **Storage 1 GB total** — video messages ≤ 10 MB (short, 720p max),
  PDF ≤ 10 MB, photos compressed on the phone. Voice is tiny.
- **Egress 5 GB/month** — media is cached on the phone after download.
- **Free projects auto-pause after 1 week of inactivity** — open the
  Supabase dashboard weekly.

## What this app is NOT

- Not end-to-end encrypted (WhatsApp is; this app protects messages
  with Supabase Auth + RLS — only chat members can read a chat).
  Never describe it as end-to-end encrypted.
- No push notifications yet (Phase 5), no 2FA yet (Phase 6).
