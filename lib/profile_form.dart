import 'l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'local_db.dart';
import 'ui.dart';

const yesNo = ['Yes', 'No', 'Not sure'];
const activities = [
  'Employed',
  'Self-employed',
  'Studying',
  'Working and studying',
  'Other',
  'Not sure',
];

class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.w,
    required this.onCancel,
    this.onSaved,
  });
  final Workspace w;
  final VoidCallback onCancel;
  final VoidCallback? onSaved;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final Json draft = Map.of(widget.w.profile);
  int step = 0;
  bool saving = false;
  String? error;
  List<String> get keys => switch (step) {
    0 => ['resident', 'activity'],
    1 => ['adult', if (draft['resident'] == 'Yes') 'insured', 'children'],
    _ => [
      if (draft['resident'] == 'Yes') 'rents',
      if (draft['resident'] == 'Yes' && draft['rents'] == 'Yes') 'home',
    ],
  };
  static const questions = {
    'resident': (
      'Do you live in the Netherlands?',
      'Used to check which housing and insurance rules to explore.',
    ),
    'activity': (
      'What is your work or study situation?',
      'Studying, including alongside work, makes DUO relevant to explore.',
    ),
    'adult': (
      'Are you 18 or older?',
      'An age band is enough to screen for healthcare and rent allowance.',
    ),
    'insured': (
      'Do you have Dutch health insurance?',
      'Dutch health insurance is one of the healthcare allowance conditions.',
    ),
    'children': (
      'Do you care for a child under 18?',
      'This helps us decide whether to suggest child benefit.',
    ),
    'rents': (
      'Do you rent your home?',
      'Rent allowance is for people renting a qualifying home.',
    ),
    'home': (
      'Is your rental home self-contained?',
      'For example, does it have its own entrance, kitchen and toilet? The official guide covers exceptions.',
    ),
  };
  Future<void> next() async {
    if (keys.any((k) => draft[k] == null)) {
      setState(
        () => error =
            'Choose an answer for each question. You can select “Not sure”.',
      );
      return;
    }
    if (step < 2 && !(step == 1 && draft['resident'] != 'Yes')) {
      setState(() {
        step++;
        error = null;
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final clean = Map<String, dynamic>.of(draft);
    if (clean['resident'] != 'Yes') {
      clean.remove('insured');
      clean.remove('rents');
    }
    if (clean['rents'] != 'Yes') clean.remove('home');
    final ok = await widget.w.change((d) {
      d['profile'] = clean;
      d['onboarded'] = true;
    });
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!ok) error = widget.w.error;
    });
    if (ok) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final total = draft['resident'] == null || draft['resident'] == 'Yes'
        ? 3
        : 2;
    return PageBody(
      AppLocalizations.of(context)!.profileHeading,
      AppLocalizations.of(context)!.profileHelp,
      [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Step ${step + 1} of $total  ·  ${['Life in the Netherlands', 'Your household', 'Your home'][step]}',
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: (step + 1) / total),
              const SizedBox(height: 22),
              for (final key in keys) ...[
                SectionTitle(questions[key]!.$1),
                Text(questions[key]!.$2),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final choice in key == 'activity' ? activities : yesNo)
                      ChoiceChip(
                        key: ValueKey('$key-$choice'),
                        label: Text(choice),
                        selected: draft[key] == choice,
                        onSelected: saving
                            ? null
                            : (_) => setState(() {
                                draft[key] = choice;
                                error = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: saving ? null : next,
                    child: Text(
                      step + 1 == total
                          ? AppLocalizations.of(context)!.saveProfile
                          : AppLocalizations.of(context)!.continueAction,
                    ),
                  ),
                  TextButton(
                    onPressed: saving
                        ? null
                        : () {
                            if (step == 0) {
                              widget.onCancel();
                            } else {
                              setState(() {
                                step--;
                                error = null;
                              });
                            }
                          },
                    child: Text(
                      step == 0
                          ? AppLocalizations.of(context)!.cancelAction
                          : AppLocalizations.of(context)!.backAction,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
