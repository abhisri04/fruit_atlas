import 'package:flutter/material.dart';

import '../models/app_branding.dart';
import '../services/accounts.dart';
import '../services/analytics.dart';
import '../theme/app_colors.dart';

/// "Save your jar": shown after a few logs to someone not signed in.
class SaveJarCard extends StatelessWidget {
  final int logged;
  final VoidCallback onLater;
  const SaveJarCard({super.key, required this.logged, required this.onLater});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('save-jar-card'),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.primary.withValues(alpha: .25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.savings_outlined, color: AppColors.primary),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Save your jar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'You\'ve added $logged things. Sign in so they\'re safe if you '
          'change or lose your phone.',
          style: const TextStyle(color: AppColors.muted, height: 1.35),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton(
              key: const ValueKey('save-jar-start'),
              onPressed: () {
                Analytics.saveJarPrompt('open').ignore();
                showSaveJarSheet(context);
              },
              child: const Text('Save my jar'),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: const ValueKey('save-jar-later'),
              onPressed: onLater,
              child: const Text('Later'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Sign in with Google or email and password. Adults only.
Future<void> showSaveJarSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _SaveJarSheet(),
);

class _SaveJarSheet extends StatefulWidget {
  const _SaveJarSheet();

  @override
  State<_SaveJarSheet> createState() => _SaveJarSheetState();
}

class _SaveJarSheetState extends State<_SaveJarSheet> {
  bool adult = false;
  bool busy = false;
  bool creating = true;
  String? error;
  String? notice;
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<bool> Function() action) async {
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      final ok = await action();
      if (ok && mounted) Navigator.pop(context);
    } on AccountException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Couldn\'t sign in. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get _emailOk =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim());

  Future<void> _withEmail() async {
    if (!_emailOk) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }
    if (password.text.length < 6) {
      setState(() => error = 'Use a password of at least 6 characters.');
      return;
    }
    await _run(
      () =>
          Accounts.signInWithEmail(email.text, password.text, create: creating),
    );
  }

  Future<void> _forgot() async {
    if (!_emailOk) {
      setState(() => error = 'Enter your email first.');
      return;
    }
    try {
      await Accounts.sendPasswordReset(email.text);
      if (mounted) {
        setState(() {
          error = null;
          notice = 'We\'ve emailed you a link to set a new password.';
        });
      }
    } on AccountException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = adult && !busy;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        22 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save your jar',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            for (final (icon, text) in const [
              (Icons.phone_iphone, 'Keep everything if you change phones'),
              (Icons.devices_outlined, 'Open the same jar on the web'),
              (Icons.lock_outline, 'Private: we never sell your data'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(text)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            CheckboxListTile(
              key: const ValueKey('save-jar-adult'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: adult,
              onChanged: (v) => setState(() => adult = v ?? false),
              title: const Text('I\'m 18 or older'),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('save-jar-google'),
                onPressed: ready ? () => _run(Accounts.signInWithGoogle) : null,
                icon: const Icon(Icons.account_circle_outlined),
                label: const Text('Continue with Google'),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Text('or', style: TextStyle(color: AppColors.muted)),
              ),
            ),
            SegmentedButton<bool>(
              key: const ValueKey('save-jar-mode'),
              segments: const [
                ButtonSegment(value: true, label: Text('Create account')),
                ButtonSegment(value: false, label: Text('Sign in')),
              ],
              selected: {creating},
              onSelectionChanged: (s) => setState(() => creating = s.first),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('save-jar-email'),
              controller: email,
              enabled: ready,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('save-jar-password'),
              controller: password,
              enabled: ready,
              obscureText: true,
              autofillHints: [
                creating ? AutofillHints.newPassword : AutofillHints.password,
              ],
              decoration: const InputDecoration(
                hintText: 'Password (6+ characters)',
                prefixIcon: Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('save-jar-email-go'),
                    onPressed: ready ? _withEmail : null,
                    child: Text(creating ? 'Create account' : 'Sign in'),
                  ),
                ),
                if (!creating)
                  TextButton(
                    key: const ValueKey('save-jar-forgot'),
                    onPressed: ready ? _forgot : null,
                    child: const Text('Forgot password?'),
                  ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  notice!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              'Signing in saves your jar to the cloud. See the privacy policy '
              'in My Life, Privacy. ${AppBranding.appName} accounts are for '
              'adults.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks once whether TriJar may count how the app is used.
Future<void> showAnalyticsConsentSheet(BuildContext context) =>
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Help make ${AppBranding.appName} better?',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text(
              'We\'d like to count how the app is used, such as which '
              'collections are popular, so we know what to build next. '
              'Your country is a rough guess from your internet connection.\n\n'
              'We never ask for your location, photos or contacts. We never '
              'see your notes or photos, and we never sell data.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('analytics-allow'),
                onPressed: () {
                  Analytics.setConsent(true).ignore();
                  Navigator.pop(context);
                },
                child: const Text('Allow'),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                key: const ValueKey('analytics-deny'),
                onPressed: () {
                  Analytics.setConsent(false).ignore();
                  Navigator.pop(context);
                },
                child: const Text('No thanks'),
              ),
            ),
            const Text(
              'You can change this any time in My Life, Privacy.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );

/// Home's quiet prompts: the analytics question (once) and "Save your jar"
/// after a few logs. Shows nothing until sign-in or analytics is set up.
class HomeJarPrompts extends StatefulWidget {
  final Future<int> Function() countLogged;
  const HomeJarPrompts({super.key, required this.countLogged});

  @override
  State<HomeJarPrompts> createState() => _HomeJarPromptsState();
}

class _HomeJarPromptsState extends State<HomeJarPrompts> {
  int logged = 0;
  bool show = false;

  @override
  void initState() {
    super.initState();
    Accounts.user.addListener(_load);
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Analytics.shouldAsk) {
        showAnalyticsConsentSheet(context).ignore();
      }
    });
  }

  @override
  void dispose() {
    Accounts.user.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!Accounts.available) return;
    final n = await widget.countLogged();
    final ask = await Accounts.shouldPrompt(n);
    if (ask && !show) Analytics.saveJarPrompt('shown').ignore();
    if (mounted) {
      setState(() {
        logged = n;
        show = ask;
      });
    }
  }

  @override
  Widget build(BuildContext context) => !show
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: SaveJarCard(
            logged: logged,
            onLater: () async {
              await Accounts.snooze();
              if (mounted) setState(() => show = false);
            },
          ),
        );
}

/// My Life's account row: save your jar, or who's signed in with sign out
/// and delete. Shows nothing until sign-in is set up.
class JarAccountCard extends StatelessWidget {
  const JarAccountCard({super.key});

  Future<void> _delete(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This deletes your account and the copy of your jar saved in the '
          'cloud. What\'s on this phone stays until you clear it. This '
          'can\'t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('account-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure == true) await Accounts.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    if (!Accounts.available) return const SizedBox.shrink();
    return ValueListenableBuilder<JarAccount?>(
      valueListenable: Accounts.user,
      builder: (context, account, _) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Card(
          key: const ValueKey('jar-account-card'),
          child: account == null
              ? ListTile(
                  leading: const Icon(
                    Icons.savings_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Save your jar'),
                  subtitle: const Text(
                    'Sign in so it\'s safe if you change phones',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showSaveJarSheet(context),
                )
              : ListTile(
                  leading: const Icon(
                    Icons.cloud_done_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Your jar is saved'),
                  subtitle: Text(account.email),
                  trailing: PopupMenuButton<String>(
                    key: const ValueKey('jar-account-menu'),
                    onSelected: (value) => value == 'delete'
                        ? _delete(context)
                        : Accounts.signOut(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'signout', child: Text('Sign out')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete account'),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
