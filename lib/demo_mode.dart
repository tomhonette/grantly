import 'package:flutter/material.dart';
import 'benefit_detail.dart';
import 'catalog.dart';
import 'local_db.dart';
import 'ui.dart';

/// A disposable workspace. Every write is held in memory; no device records are read.
Workspace createDemoWorkspace() {
  final db = LocalDb(reader: () async => '[]', writer: (_) async {});
  final data = migrate({'guest': true, 'name': 'Alex Morgan'});
  data['onboarded'] = true;
  data['profile'] = {
    'resident': 'Yes',
    'activity': 'Employed',
    'adult': 'Yes',
    'insured': 'Yes',
    'children': 'No',
    'rents': 'Yes',
    'home': 'Yes',
    'income': '€31,000 gross / year (illustrative)',
  };
  final health = newPlan(supports[0]);
  rows(health, 'items').first['status'] = 'Ready';
  health['status'] = 'Preparing documents';
  final rent = newPlan(supports[1]);
  rent['status'] = 'Not started';
  data['plans'] = {'health': health, 'rent': rent};
  data['documents'] = [
    {
      'id': 'demo-insurance',
      'name': 'Insurance policy',
      'category': 'Health insurance',
      'benefit': 'health',
      'status': 'Ready',
      'sample': 'Insurance policy',
    },
    {
      'id': 'demo-rental',
      'name': 'Rental agreement',
      'category': 'Housing',
      'benefit': 'rent',
      'status': 'To obtain',
      'sample': 'Rental agreement',
    },
  ];
  data['dates'] = [
    {
      'id': 'demo-review',
      'name': 'Review rent allowance conditions',
      'type': 'Follow-up',
      'benefit': 'rent',
      'date': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      'done': false,
    },
  ];
  return Workspace(data, db);
}

class DemoModeScreen extends StatefulWidget {
  const DemoModeScreen({super.key});
  @override
  State<DemoModeScreen> createState() => _DemoModeScreenState();
}

class _DemoModeScreenState extends State<DemoModeScreen> {
  late Workspace w = createDemoWorkspace();
  int step = 0;
  static const labels = [
    'Introduction',
    'Your profile',
    'Your matches',
    'Documents & tasks',
    'Test evidence',
  ];
  void reset() {
    w.dispose();
    setState(() {
      w = createDemoWorkspace();
      step = 0;
    });
  }

  void next() => setState(() => step = (step + 1).clamp(0, 4));
  void back() => setState(() => step = (step - 1).clamp(0, 4));
  @override
  void dispose() {
    w.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: w,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Brand(),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Center(child: StatusLabelInlineDemo()),
          ),
          IconButton(
            tooltip: 'Reset demo',
            onPressed: reset,
            icon: const Icon(Icons.restart_alt),
          ),
          IconButton(
            tooltip: 'Close demo',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: SingleChildScrollView(
                      key: ValueKey(step),
                      padding: const EdgeInsets.all(28),
                      child: _content(),
                    ),
                  ),
                ),
              ),
            ),
            _navigation(),
          ],
        ),
      ),
    ),
  );

  Widget _content() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'STEP ${step + 1} / 5   •   ${labels[step].toUpperCase()}',
        style: const TextStyle(
          color: blue,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
      ),
      const SizedBox(height: 17),
      switch (step) {
        0 => _intro(),
        1 => _profile(),
        2 => _matches(),
        3 => _documents(),
        _ => _evidence(),
      },
    ],
  );

  Widget _intro() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HeroPanel(
        title: 'Find the support you may be missing.',
        description:
            'Grantly helps newcomers in the Netherlands discover relevant benefits and stay on top of the paperwork.',
        action: FilledButton.icon(
          onPressed: next,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Get Started'),
        ),
      ),
      const SizedBox(height: 24),
      const Wrap(
        spacing: 14,
        runSpacing: 12,
        children: [
          _ValueCard(
            Icons.person_search_outlined,
            'Tell us about you',
            'A few quick answers.',
          ),
          _ValueCard(
            Icons.auto_awesome_outlined,
            'See possible support',
            'Clear preliminary results.',
          ),
          _ValueCard(
            Icons.folder_open_outlined,
            'Stay organised',
            'Documents and next steps.',
          ),
        ],
      ),
      const SizedBox(height: 20),
      const Text(
        'Pitch demo • fictional information only',
        style: TextStyle(color: muted),
      ),
    ],
  );

  Widget _profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'A profile in seconds',
        style: TextStyle(fontSize: 34, color: ink, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 5),
      const Text(
        'Meet Alex: an international resident working and renting in the Netherlands. All details below are fictional and illustrative.',
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _choice('Living in the Netherlands', 'resident', ['Yes', 'No']),
          _choice('Employment status', 'activity', [
            'Employed',
            'Studying',
            'Working and studying',
          ]),
          _choice('Age 18 or over', 'adult', ['Yes', 'No']),
          _choice('Dutch health insurance', 'insured', ['Yes', 'No']),
          _choice('Renting a home', 'rents', ['Yes', 'No']),
          _choice('Self-contained home', 'home', ['Yes', 'No']),
          _choice('Children under 18', 'children', ['No', 'Yes']),
          _choice('Gross annual income · illustrative', 'income', [
            '€31,000 gross / year (illustrative)',
            'Unknown',
          ]),
        ],
      ),
      const SizedBox(height: 18),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: next,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Show my possible benefits'),
        ),
      ),
    ],
  );

  Widget _choice(String title, String key, List<String> options) => SizedBox(
    width: 350,
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 5,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option, style: const TextStyle(fontSize: 13)),
                  selected: w.profile[key] == option,
                  onSelected: (_) =>
                      w.change((d) => (d['profile'] as Json)[key] = option),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _matches() {
    final relevant = supports
        .where(
          (s) =>
              ['health', 'rent'].contains(s.id) &&
              assess(s, w.profile).fit != Fit.unlikely,
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Your possible matches',
          style: TextStyle(
            fontSize: 34,
            color: ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Preliminary screening only. Income, assets, household details and official rules still need checking.',
        ),
        const SizedBox(height: 19),
        if (relevant.isEmpty)
          const Panel(
            child: Text('Update your profile to see possible matches.'),
          ),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 16,
            runSpacing: 10,
            children: [
              for (final s in relevant)
                SizedBox(
                  width: constraints.maxWidth > 750
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth,
                  child: BenefitCard(
                    s,
                    w,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => BenefitDetail(s, w)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Recommended next action'),
              Text(
                'Confirm current conditions with Dienst Toeslagen, then prepare the documents in your checklist. No application is submitted by this demo.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _documents() {
    final plans = <(Support, Json)>[
      (supports[0], w.plans['health']),
      (supports[1], w.plans['rent']),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Keep every application moving',
          style: TextStyle(
            fontSize: 34,
            color: ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Illustrative checklist, status and personal reminder for the fictional profile.',
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final (s, plan) in plans)
                SizedBox(
                  width: constraints.maxWidth > 750
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth,
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle('${s.dutch} · ${s.title}'),
                        DropdownButtonFormField<String>(
                          key: ValueKey('status-${s.id}'),
                          initialValue: plan['status'],
                          decoration: const InputDecoration(
                            labelText: 'Application status',
                          ),
                          items: applicationStates
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) w.setStage(s, v);
                          },
                        ),
                        const SizedBox(height: 8),
                        for (final item in rows(plan, 'items'))
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(item['name']),
                            subtitle: Text(
                              item['status'] == 'Ready'
                                  ? 'Ready'
                                  : 'Missing · illustrative',
                            ),
                            value: item['status'] == 'Ready',
                            onChanged: (v) => w.change(
                              (d) => rows(d['plans'][s.id], 'items').firstWhere(
                                (i) => i['id'] == item['id'],
                              )['status'] = v == true ? 'Ready' : 'To obtain',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Panel(
          child: Row(
            children: [
              const Icon(Icons.event_outlined, color: blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upcoming task · illustrative',
                      style: TextStyle(fontWeight: FontWeight.w700, color: ink),
                    ),
                    Text(
                      'Review rent allowance conditions · ${dateLabel(context, w.dates.first['date'])}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _evidence() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'What the prototype test showed',
        style: TextStyle(fontSize: 34, color: ink, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 20),
      const HeroPanel(
        title: 'Prototype Test T-01',
        description: 'Research result from the existing Evidence Trail.',
      ),
      const SizedBox(height: 18),
      LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            _metric(
              'Time to see benefit results: 20 seconds',
              constraints.maxWidth > 750
                  ? (constraints.maxWidth - 16) / 2
                  : constraints.maxWidth,
            ),
            _metric(
              'Estimated manual research time: approximately 10 minutes',
              constraints.maxWidth > 750
                  ? (constraints.maxWidth - 16) / 2
                  : constraints.maxWidth,
            ),
          ],
        ),
      ),
      const SizedBox(height: 15),
      const Text(
        'Manual research time was estimated by the participant, not independently measured.',
        style: TextStyle(color: muted, fontSize: 14),
      ),
    ],
  );
  Widget _metric(String text, double width) => SizedBox(
    width: width,
    child: Panel(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          text,
          style: const TextStyle(
            color: ink,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );

  Widget _navigation() => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1160),
        child: Row(
          children: [
            TextButton.icon(
              onPressed: step == 0 ? null : back,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                children: [
                  for (var i = 0; i < labels.length; i++)
                    ActionChip(
                      label: Text('${i + 1}. ${labels[i]}'),
                      backgroundColor: i == step
                          ? const Color(0xFFE7E9FF)
                          : null,
                      onPressed: () => setState(() => step = i),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: reset,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset'),
            ),
            FilledButton.icon(
              onPressed: step == 4 ? null : next,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Next'),
            ),
          ],
        ),
      ),
    ),
  );
}

class StatusLabelInlineDemo extends StatelessWidget {
  const StatusLabelInlineDemo({super.key});
  @override
  Widget build(BuildContext context) => const StatusLabel('DEMO MODE');
}

class _ValueCard extends StatelessWidget {
  const _ValueCard(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: blue, size: 29),
          const SizedBox(height: 13),
          SectionTitle(title),
          Text(subtitle),
        ],
      ),
    ),
  );
}
