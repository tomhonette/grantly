import 'l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'local_db.dart';
import 'ui.dart';
import 'profile_form.dart';
import 'workspace_screen.dart';
import 'demo_mode.dart';

void main() => runApp(const MoneyPilot());

class MoneyPilot extends StatelessWidget {
  const MoneyPilot({super.key, this.db});
  final LocalDb? db;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Grantly',
    debugShowCheckedModeBanner: false,
    theme: grantlyTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Entry(db: db),
    routes: {'/demo': (_) => const DemoModeScreen()},
  );
}

class Entry extends StatefulWidget {
  const Entry({super.key, this.db});
  final LocalDb? db;
  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  late final db = widget.db ?? LocalDb();
  Workspace? workspace;
  bool busy = false, register = false, account = false;
  String error = '';
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  @override
  void dispose() {
    for (final c in [name, email, password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit({bool guest = false}) async {
    if (busy) return;
    if (!guest &&
        (email.text.trim().isEmpty ||
            password.text.length < 6 ||
            (register &&
                (name.text.trim().isEmpty ||
                    !RegExp(
                      r'^[^@ ]+@[^@ ]+\.[^@ ]+$',
                    ).hasMatch(email.text.trim()))))) {
      setState(
        () => error =
            'Enter your details and a password of at least 6 characters.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      Json? found;
      if (guest) {
        found = await db.guest();
      } else {
        if (register) {
          final issue = await db.signUp(
            name.text.trim(),
            email.text.trim(),
            password.text,
          );
          if (issue != null) {
            setState(() => error = issue);
            return;
          }
        }
        found = await db.login(email.text.trim(), password.text);
      }
      if (!mounted) return;
      if (found == null) {
        setState(() => error = 'Email or password is incorrect.');
        return;
      }
      final session = Workspace(found, db);
      password.clear();
      setState(() => workspace = session);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not open local storage. Check your device or browser settings and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void exit() {
    setState(() {
      workspace = null;
      account = false;
      register = false;
      error = '';
      email.clear();
      name.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = workspace;
    if (w != null) {
      return AnimatedBuilder(
        animation: w,
        builder: (context, _) => w.data['onboarded'] == true
            ? WorkspaceScreen(w: w, onExit: exit)
            : Scaffold(
                body: SafeArea(
                  child: ProfileForm(w: w, onCancel: exit),
                ),
              ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Brand(),
                  const SizedBox(height: 32),
                  HeroPanel(
                    title: AppLocalizations.of(context)!.headline,
                    description: AppLocalizations.of(context)!.welcome,
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!account) ...[
                          const SectionTitle('Your personal workspace'),
                          const Text(
                            'Try a short profile. Your answers and progress stay on this device.',
                          ),
                          const SizedBox(height: 16),
                          pill(
                            AppLocalizations.of(context)!.openWorkspace,
                            () => submit(guest: true),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() => account = true),
                            child: const Text('Use a local account'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/demo'),
                            icon: const Icon(Icons.play_circle_outline),
                            label: const Text('Open pitch Demo Mode'),
                          ),
                        ] else ...[
                          SectionTitle(
                            register ? 'Create a local account' : 'Sign in',
                          ),
                          const Text(
                            'For this prototype, use a demo email and a unique demo password.',
                          ),
                          const SizedBox(height: 14),
                          if (register)
                            field(name, 'Display name', Icons.person_outline),
                          field(email, 'Email address', Icons.mail_outline),
                          field(
                            password,
                            'Password',
                            Icons.lock_outline,
                            secret: true,
                          ),
                          pill(
                            register ? 'Create account' : 'Sign in',
                            () => submit(),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    register = !register;
                                    error = '';
                                  }),
                            child: Text(
                              register
                                  ? 'Already registered? Sign in'
                                  : 'New here? Create an account',
                            ),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    account = false;
                                    error = '';
                                  }),
                            child: const Text('Back'),
                          ),
                        ],
                        if (busy) const LinearProgressIndicator(),
                        if (error.isNotEmpty)
                          Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Independent university prototype • Maastricht University BCS3220',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget field(
    TextEditingController c,
    String hint,
    IconData icon, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      obscureText: secret,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: blue),
        filled: true,
        fillColor: const Color(0xFFF6F7FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
  Widget pill(String label, VoidCallback action) => SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton(
      onPressed: busy ? null : action,
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          const Icon(Icons.arrow_forward),
        ],
      ),
    ),
  );
}
