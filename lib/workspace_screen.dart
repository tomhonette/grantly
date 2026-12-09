import 'l10n/app_localizations.dart';
import 'language_guide.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'local_db.dart';
import 'ui.dart';
import 'benefit_detail.dart';
import 'profile_form.dart';
import 'organizer.dart';

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key, required this.w, required this.onExit});
  final Workspace w;
  final VoidCallback onExit;
  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  Workspace get w => widget.w;
  int tab = 0;
  String search = '';
  final query = TextEditingController();
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void go(int i) {
    setState(() => tab = i);
  }

  void open(Support s) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => BenefitDetail(s, w)));
  List<Support> get ranked => [...supports]
    ..sort((a, b) {
      final diff = assess(
        a,
        w.profile,
      ).fit.index.compareTo(assess(b, w.profile).fit.index);
      return diff != 0 ? diff : supports.indexOf(a) - supports.indexOf(b);
    });
  void profileForm() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: SafeArea(
          child: ProfileForm(
            w: w,
            onCancel: () => Navigator.pop(c),
            onSaved: () => Navigator.pop(c),
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final destinations = [
      (t.dashboard, Icons.dashboard_outlined),
      (t.discover, Icons.travel_explore),
      (t.applications, Icons.bookmarks_outlined),
      (t.documents, Icons.folder_outlined),
      (t.calendar, Icons.event_outlined),
      (t.profile, Icons.person_outline),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final body = switch (tab) {
      0 => dashboard(),
      1 => discovery(),
      2 => applications(),
      3 => DocumentsView(w, open),
      4 => CalendarView(w),
      _ => profile(),
    };
    return Scaffold(
      appBar: AppBar(title: const Brand(), backgroundColor: Colors.white),
      drawer: wide
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    const Padding(padding: EdgeInsets.all(22), child: Brand()),
                    for (var i = 0; i < destinations.length; i++)
                      ListTile(
                        selected: tab == i,
                        leading: Icon(destinations[i].$2),
                        title: Text(destinations[i].$1),
                        onTap: () {
                          Navigator.pop(context);
                          go(i);
                        },
                      ),
                  ],
                ),
              ),
            ),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              NavigationRail(
                extended: true,
                selectedIndex: tab,
                onDestinationSelected: go,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                      icon: Icon(d.$2),
                      label: Text(d.$1),
                    ),
                ],
              ),
            Expanded(
              child: Column(
                children: [
                  if (w.busy) const LinearProgressIndicator(),
                  if (w.error != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(w.error!),
                    ),
                  Expanded(
                    child: AbsorbPointer(absorbing: w.busy, child: body),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab <= 3 ? tab : 4,
              onDestinationSelected: (i) {
                if (i < 4) {
                  go(i);
                } else {
                  showModalBottomSheet(
                    context: context,
                    builder: (c) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final j in [4, 5])
                            ListTile(
                              leading: Icon(destinations[j].$2),
                              title: Text(destinations[j].$1),
                              onTap: () {
                                Navigator.pop(c);
                                go(j);
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                }
              },
              destinations: [
                for (final i in [0, 1, 2, 3])
                  NavigationDestination(
                    icon: Icon(destinations[i].$2),
                    label: ['Home', 'Discover', 'Plans', 'Docs'][i],
                  ),
                const NavigationDestination(
                  icon: Icon(Icons.more_horiz),
                  label: 'More',
                ),
              ],
            ),
    );
  }

  Widget dashboard() {
    final dates = sortedDates(w).where((d) => d['done'] != true).toList();
    final needed = outstanding(w);
    final next = ranked.first;
    return PageBody('Dashboard', 'Your Dutch financial support workspace.', [
      HeroPanel(
        title: w.plans.isEmpty
            ? 'Find your starting point'
            : 'Your applications at a glance',
        description: w.plans.isEmpty
            ? 'Your profile is ready. Explore the suggested schemes and check the official conditions.'
            : '${w.plans.length} tracked · ${needed.length} outstanding checklist items',
        action: FilledButton.tonal(
          onPressed: () => go(w.plans.isEmpty ? 1 : 2),
          child: Text(
            w.plans.isEmpty ? 'Discover benefits' : 'View my applications',
          ),
        ),
      ),
      const SizedBox(height: 20),
      const SectionTitle('Your next steps'),
      if (needed.isNotEmpty)
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.checklist),
            title: Text(needed.first.item['name']),
            subtitle: Text(needed.first.scheme.title),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(needed.first.scheme),
          ),
        ),
      if ((w.data['reminders'] ?? true) && dates.isNotEmpty)
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(dates.first['name']),
            subtitle: Text(
              'Your date · ${dateLabel(context, dates.first['date'])}',
            ),
            onTap: () => go(4),
          ),
        ),
      if (needed.isEmpty && dates.isEmpty)
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(next.icon),
            title: Text('Review ${next.title.toLowerCase()}'),
            subtitle: Text(assess(next, w.profile).reason),
            onTap: () => open(next),
          ),
        ),
      const SectionTitle('From your profile'),
      BenefitCard(next, w, () => open(next)),
    ]);
  }

  Widget discovery() {
    final visible = ranked
        .where(
          (s) => '${s.title} ${s.dutch} ${s.agency}'.toLowerCase().contains(
            search,
          ),
        )
        .toList();
    return PageBody(
      'Discover benefits',
      'Preliminary matches based on your answers. Each agency makes its own decision.',
      [
        TextField(
          controller: query,
          onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            labelText: 'Search benefits',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          Panel(
            child: Column(
              children: [
                const Text('No schemes match this search.'),
                TextButton(
                  onPressed: () {
                    query.clear();
                    setState(() => search = '');
                  },
                  child: const Text('Clear search'),
                ),
              ],
            ),
          ),
        for (final s in visible) BenefitCard(s, w, () => open(s)),
      ],
    );
  }

  Widget applications() {
    final history = [
      for (final s in supports)
        if (w.plans.containsKey(s.id))
          for (final h in rows(w.plans[s.id], 'history')) (s: s, h: h),
    ]..sort((a, b) => (b.h['at'] as String).compareTo(a.h['at']));
    return PageBody(
      'My applications',
      'Track your own progress from preparation to decision.',
      [
        if (w.plans.isEmpty)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Start your first plan'),
                const Text(
                  'Open a benefit and choose “Track this benefit” to create a checklist.',
                ),
                TextButton(
                  onPressed: () => go(1),
                  child: const Text('Discover benefits'),
                ),
              ],
            ),
          ),
        for (final s in supports)
          if (w.plans[s.id] != null)
            Panel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(s.icon),
                title: Text(s.title),
                subtitle: Text(
                  '${w.plans[s.id]['status']} · ${rows(w.plans[s.id], 'items').where(missing).length} outstanding items',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(s),
              ),
            ),
        const SectionTitle('Application timeline'),
        if (history.isEmpty)
          const Text('Status changes you record will appear here.'),
        for (final e in history)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(e.h['status']),
            subtitle: Text(
              '${e.s.title} · ${dateLabel(context, e.h['at'])} · Self-reported',
            ),
          ),
      ],
    );
  }

  Widget profile() => PageBody(
    'Profile & settings',
    'Manage the answers used for your matches and the information saved here.',
    [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(w.data['name'] ?? 'Your local workspace'),
            Text('Work or study: ${w.profile['activity']}'),
            Text('Living in the Netherlands: ${w.profile['resident']}'),
            TextButton.icon(
              onPressed: profileForm,
              icon: const Icon(Icons.tune),
              label: const Text('Edit my profile'),
            ),
          ],
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Language & document help'),
            const Text('Interface language: English'),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LanguageGuide()),
              ),
              child: const Text('Open Dutch language guide'),
            ),
          ],
        ),
      ),
      Panel(
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dashboard reminders'),
          subtitle: const Text(
            'Show your next unfinished date when you open Grantly.',
          ),
          value: w.data['reminders'] ?? true,
          onChanged: (v) => w.change((d) => d['reminders'] = v),
        ),
      ),
      const Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle('Proposed subscription'),
            Text(
              '€2.99 per month',
              style: TextStyle(
                fontSize: 24,
                color: ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Proposed price for the full service. This prototype is free to explore. Willingness to pay is still being researched.',
            ),
          ],
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Local privacy controls'),
            const Text(
              'Anyone with access to this browser or device may be able to read its stored data. Use sample information. Clearing this workspace removes your profile, plans, dates and document labels.',
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: widget.onExit,
                  child: const Text('Sign out'),
                ),
                TextButton(
                  onPressed: () async {
                    if (!await confirm(
                      context,
                      'Delete this workspace?',
                      'Your saved data in this workspace will be removed from this device.',
                      'Delete workspace',
                    )) {
                      return;
                    }
                    try {
                      await w.db.remove(w.data);
                      widget.onExit();
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not delete the workspace. Try again.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Delete local workspace'),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
