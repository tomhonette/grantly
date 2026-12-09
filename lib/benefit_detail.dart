import 'package:flutter/material.dart';
import 'catalog.dart';
import 'local_db.dart';
import 'organizer.dart';
import 'ui.dart';

Color fitColor(Fit fit) => switch (fit) {
  Fit.potential => const Color(0xFF146249),
  Fit.unknown => const Color(0xFF795618),
  Fit.unlikely => muted,
};

class BenefitCard extends StatelessWidget {
  const BenefitCard(this.s, this.w, this.open, {super.key});
  final Support s;
  final Workspace w;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final a = assess(s, w.profile), tracked = w.plans.containsKey(s.id);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFECEFFF),
                foregroundColor: blue,
                child: Icon(s.icon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.dutch, style: const TextStyle(color: muted)),
                    SectionTitle(s.title),
                  ],
                ),
              ),
            ],
          ),
          Text(s.subtitle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusLabelInline(a.fit.label, fitColor(a.fit)),
              if (tracked) const StatusLabelInline('Already tracking', blue),
            ],
          ),
          const SizedBox(height: 8),
          Text(a.reason),
          Text('Still to check: ${s.check}'),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              children: [
                FilledButton.tonal(
                  onPressed: open,
                  child: Text(tracked ? 'Open my plan' : 'View benefit'),
                ),
                LinkButton(s.agency, s.source),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatusLabelInline extends StatelessWidget {
  const StatusLabelInline(this.text, this.color, {super.key});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
    ),
  );
}

class BenefitDetail extends StatelessWidget {
  const BenefitDetail(this.s, this.w, {super.key});
  final Support s;
  final Workspace w;
  Future<void> addItem(BuildContext c) async {
    final res = await edit(
      c,
      const Editor(title: 'Add a checklist item', fields: {'Item name': []}),
    );
    if (res == null) return;
    await w.change(
      (d) => (d['plans'][s.id]['items'] as List).add({
        'id': newId(),
        'name': res['Item name'],
        'origin': 'Your task',
        'status': 'Not started',
      }),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: w,
    builder: (context, _) {
      final a = assess(s, w.profile), plan = w.plans[s.id] as Json?;
      return Scaffold(
        appBar: AppBar(title: Text(s.dutch)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: w.busy,
            child: PageBody(s.title, s.subtitle, [
              if (w.busy) const LinearProgressIndicator(),
              if (w.error != null) Text(w.error!),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusLabel(a.fit.label, color: fitColor(a.fit)),
                    const SizedBox(height: 10),
                    Text(a.reason),
                    const SizedBox(height: 12),
                    const SectionTitle('What to check next'),
                    Text(s.check),
                    LinkButton('Check conditions with ${s.agency}', s.source),
                  ],
                ),
              ),
              if (plan == null)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Start a preparation list'),
                      const Text(
                        'Track this benefit to save a checklist, dates and application progress.',
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => w.track(s),
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Track this benefit'),
                      ),
                    ],
                  ),
                ),
              if (plan != null)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Application progress'),
                      const Text('You manage this status yourself.'),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey(plan['status']),
                        initialValue: plan['status'],
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Application status',
                        ),
                        items: applicationStates
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) w.setStage(s, v);
                        },
                      ),
                      TextButton.icon(
                        onPressed: () => editDate(context, w, benefit: s.id),
                        icon: const Icon(Icons.event_outlined),
                        label: const Text('Add a date'),
                      ),
                    ],
                  ),
                ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Document checklist'),
                    const Text(
                      'Each item shows its source. Suggested items are aids for preparation. Check with the agency before sending documents.',
                    ),
                    if (plan == null)
                      for (final d in s.docs)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.description_outlined),
                          title: Text(d),
                          subtitle: Text(itemOrigin(s, d)),
                        ),
                    if (plan != null) ...[
                      for (final item in rows(plan, 'items'))
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                              Text(item['origin']),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                key: ValueKey(
                                  '${item['id']}-${item['status']}',
                                ),
                                initialValue: item['status'],
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Status for ${item['name']}',
                                ),
                                items: documentStates
                                    .map(
                                      (v) => DropdownMenuItem(
                                        value: v,
                                        child: Text(v),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    w.change((d) {
                                      final target =
                                          rows(
                                            d['plans'][s.id],
                                            'items',
                                          ).firstWhere(
                                            (i) => i['id'] == item['id'],
                                          );
                                      target['status'] = v;
                                      for (final doc
                                          in rows(d, 'documents').where(
                                            (doc) =>
                                                doc['id'] ==
                                                target['documentId'],
                                          )) {
                                        doc['status'] = v;
                                      }
                                    });
                                  }
                                },
                              ),
                              if (w.documents.any(
                                (doc) => doc['benefit'] == s.id,
                              ))
                                TextButton.icon(
                                  icon: const Icon(Icons.attach_file),
                                  label: Text(
                                    item['documentId'] == null
                                        ? 'Link library document'
                                        : 'Change linked document',
                                  ),
                                  onPressed: () async {
                                    final docs = w.documents
                                        .where(
                                          (doc) =>
                                              doc['benefit'] == s.id &&
                                              !rows(plan, 'items').any(
                                                (other) =>
                                                    other['id'] != item['id'] &&
                                                    other['documentId'] ==
                                                        doc['id'],
                                              ),
                                        )
                                        .toList();
                                    final chosen = await showDialog<String>(
                                      context: context,
                                      builder: (c) => SimpleDialog(
                                        title: const Text(
                                          'Link a sample document',
                                        ),
                                        children: [
                                          if (docs.isEmpty)
                                            const Padding(
                                              padding: EdgeInsets.all(16),
                                              child: Text(
                                                'All documents for this benefit are already linked.',
                                              ),
                                            ),
                                          for (final doc in docs)
                                            SimpleDialogOption(
                                              onPressed: () =>
                                                  Navigator.pop(c, doc['id']),
                                              child: Text(doc['name']),
                                            ),
                                          if (item['documentId'] != null)
                                            SimpleDialogOption(
                                              onPressed: () =>
                                                  Navigator.pop(c, ''),
                                              child: const Text(
                                                'Unlink document',
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                    if (chosen == null) return;
                                    await w.change((d) {
                                      final target =
                                          rows(
                                            d['plans'][s.id],
                                            'items',
                                          ).firstWhere(
                                            (i) => i['id'] == item['id'],
                                          );
                                      if (chosen.isEmpty) {
                                        target.remove('documentId');
                                        return;
                                      }
                                      target['documentId'] = chosen;
                                      target['status'] = rows(d, 'documents')
                                          .firstWhere(
                                            (doc) => doc['id'] == chosen,
                                          )['status'];
                                    });
                                  },
                                ),
                              if (item['origin'] == 'Your task')
                                TextButton(
                                  onPressed: () async {
                                    if (await confirm(
                                      context,
                                      'Remove task?',
                                      item['name'],
                                      'Remove',
                                    )) {
                                      await w.change(
                                        (d) =>
                                            (d['plans'][s.id]['items'] as List)
                                                .removeWhere(
                                                  (i) => i['id'] == item['id'],
                                                ),
                                      );
                                    }
                                  },
                                  child: const Text('Remove task'),
                                ),
                            ],
                          ),
                        ),
                      TextButton.icon(
                        onPressed: () => addItem(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Add checklist item'),
                      ),
                    ],
                    if (s.id == 'study') ...[
                      const Divider(),
                      const SectionTitle('Official evidence guidance'),
                      const Text(
                        'For some EU/EEA, Swiss and UK applicants using an employment route, DUO lists a signed employment contract. Use the route-specific list to check what applies to you.',
                      ),
                      const LinkButton(
                        'Read DUO’s document list',
                        duoDocuments,
                      ),
                    ],
                  ],
                ),
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('How to apply'),
                    Text(s.process),
                    LinkButton(
                      s.id == 'local'
                          ? 'Find your municipality'
                          : 'Application instructions',
                      s.apply,
                    ),
                    const Divider(),
                    const SectionTitle('Deadlines and changes'),
                    Text(s.timing),
                  ],
                ),
              ),
              if (plan != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () async {
                      if (await confirm(
                        context,
                        'Stop tracking this benefit?',
                        'This removes its checklist and status history. Your saved documents and dates stay in their libraries.',
                        'Stop tracking',
                      )) {
                        await w.change(
                          (d) => (d['plans'] as Json).remove(s.id),
                        );
                      }
                    },
                    child: const Text('Stop tracking'),
                  ),
                ),
            ]),
          ),
        ),
      );
    },
  );
}
