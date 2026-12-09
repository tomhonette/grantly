import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'language_guide.dart';
import 'local_db.dart';
import 'ui.dart';

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.title,
    required this.fields,
    this.initial = const {},
    this.date = false,
    this.action = 'Save',
  });
  final String title, action;
  final Map<String, List<String>> fields;
  final Map<String, String> initial;
  final bool date;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final values = Map<String, String>.from(widget.initial);
  final form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: SizedBox(
      width: 400,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in widget.fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: field.value.isEmpty
                    ? TextFormField(
                        initialValue: values[field.key],
                        maxLength: 80,
                        decoration: InputDecoration(labelText: field.key),
                        onChanged: (v) => values[field.key] = v.trim(),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                      )
                    : DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: values[field.key],
                        decoration: InputDecoration(labelText: field.key),
                        items: field.value
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => values[field.key] = v!),
                        validator: (v) => v == null ? 'Choose an option' : null,
                      ),
              ),
            if (widget.date)
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  values['Date'] == null
                      ? 'Choose date'
                      : dateLabel(context, values['Date']!),
                ),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate:
                        DateTime.tryParse(values['Date'] ?? '') ??
                        DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2200),
                  );
                  if (d != null) {
                    setState(() => values['Date'] = d.toIso8601String());
                  }
                },
              ),
            if (widget.date && values['dateError'] == 'yes')
              const Text('Choose a date for this task.'),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (!form.currentState!.validate()) return;
          if (widget.date && values['Date'] == null) {
            setState(() => values['dateError'] = 'yes');
            return;
          }
          values.remove('dateError');
          Navigator.pop(context, values);
        },
        child: Text(widget.action),
      ),
    ],
  );
}

Future<Map<String, String>?> edit(BuildContext c, Editor editor) =>
    showDialog<Map<String, String>>(context: c, builder: (_) => editor);
const unassigned = 'Unassigned';
final schemeNames = [unassigned, ...supports.map((s) => s.title)];
String schemeName(String? id) =>
    supports.where((s) => s.id == id).firstOrNull?.title ?? unassigned;
String? schemeId(String? name) =>
    supports.where((s) => s.title == name).firstOrNull?.id;

String sampleAsset(String name) =>
    'assets/samples/${name.toLowerCase().replaceAll(' ', '_')}.txt';
Future<void> previewSample(BuildContext c, String sample) async {
  try {
    final body = await rootBundle.loadString(sampleAsset(sample));
    if (!c.mounted) return;
    await showDialog(
      context: c,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(sample),
        content: SelectableText(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(
        const SnackBar(content: Text('This sample could not be opened.')),
      );
    }
  }
}

Future<void> editDocument(BuildContext c, Workspace w, {Json? existing}) async {
  String? sample = existing?['sample'];
  if (sample == null) {
    final pick = await edit(
      c,
      Editor(
        title: 'Select a synthetic file',
        fields: {'Sample file': samples.keys.toList()},
        action: 'Choose file',
      ),
    );
    if (pick == null || !c.mounted) return;
    sample = pick['Sample file']!;
  }
  final result = await edit(
    c,
    Editor(
      title: existing == null ? 'Add sample document' : 'Edit document',
      action: existing == null ? 'Add document' : 'Save',
      fields: {
        'Document name': [],
        'Category': categories,
        'Benefit': schemeNames,
        'Status': documentStates,
      },
      initial: {
        'Document name': existing?['name'] ?? sample,
        'Category': existing?['category'] ?? samples[sample]!,
        'Benefit': schemeName(existing?['benefit']),
        'Status': existing?['status'] ?? 'Ready',
      },
    ),
  );
  if (result == null) return;
  await w.change((d) {
    final list = d['documents'] as List;
    final rec = {
      'id': existing?['id'] ?? newId(),
      'sample': sample,
      'name': result['Document name'],
      'category': result['Category'],
      'benefit': schemeId(result['Benefit']),
      'status': result['Status'],
    };
    if (existing != null) {
      for (final plan in (d['plans'] as Json).entries) {
        for (final item in rows(
          plan.value,
          'items',
        ).where((i) => i['documentId'] == existing['id'])) {
          if (rec['benefit'] == plan.key) {
            item['status'] = rec['status'];
          } else {
            item.remove('documentId');
          }
        }
      }
    }
    if (existing == null) {
      list.add(rec);
    } else {
      list[list.indexWhere((e) => e['id'] == existing['id'])] = rec;
    }
  });
}

Future<void> editDate(
  BuildContext c,
  Workspace w, {
  Json? existing,
  String? benefit,
}) async {
  final result = await edit(
    c,
    Editor(
      title: existing == null ? 'Add a date' : 'Edit date',
      fields: {
        'Task': [],
        'Type': ['Deadline', 'Renewal', 'Follow-up'],
        'Benefit': schemeNames,
      },
      date: true,
      initial: {
        if (existing != null) 'Task': existing['name'],
        if (existing != null) 'Date': existing['date'],
        'Benefit': schemeName(existing?['benefit'] ?? benefit),
        'Type': existing?['type'] ?? 'Deadline',
      },
    ),
  );
  if (result == null) return;
  await w.change((d) {
    final list = d['dates'] as List;
    final rec = {
      'id': existing?['id'] ?? newId(),
      'name': result['Task'],
      'type': result['Type'],
      'date': result['Date'],
      'benefit': schemeId(result['Benefit']),
      'done': existing?['done'] ?? false,
    };
    if (existing == null) {
      list.add(rec);
    } else {
      list[list.indexWhere((e) => e['id'] == existing['id'])] = rec;
    }
  });
}

List<Json> sortedDates(Workspace w) => List<Json>.of(w.dates)
  ..sort((a, b) {
    if (a['done'] != b['done']) return a['done'] == true ? 1 : -1;
    return (a['date'] as String).compareTo(b['date']);
  });
bool missing(Json item) => !['Ready', 'Submitted'].contains(item['status']);
List<({Support scheme, Json item})> outstanding(Workspace w) => [
  for (final s in supports)
    if (w.plans.containsKey(s.id))
      for (final i in rows(w.plans[s.id], 'items'))
        if (missing(i)) (scheme: s, item: i),
];

class DocumentsView extends StatelessWidget {
  const DocumentsView(this.w, this.open, {super.key});
  final Workspace w;
  final void Function(Support) open;
  @override
  Widget build(BuildContext context) {
    final needed = outstanding(w);
    return PageBody(
      'Documents',
      'Organise sample files and see what is still on your preparation lists.',
      [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Document library'),
              const Text(
                'Demo upload uses five synthetic files. Only their labels are saved on this device. Keep real documents and identifying information out of this workspace.',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => editDocument(context, w),
                icon: const Icon(Icons.add),
                label: const Text('Add sample document'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.translate),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LanguageGuide()),
                ),
                label: const Text('Understand Dutch paperwork'),
              ),
            ],
          ),
        ),
        if (w.documents.isEmpty)
          const Panel(
            child: Text(
              'Your library is empty. Choose a sample file to practise adding a document.',
            ),
          ),
        for (final d in w.documents)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(d['name']),
                Text(
                  'Synthetic file · ${d['category']} · ${schemeName(d['benefit'])}',
                ),
                StatusLabel(d['status']),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => previewSample(context, d['sample']),
                      child: const Text('View sample'),
                    ),
                    TextButton(
                      onPressed: () => editDocument(context, w, existing: d),
                      child: const Text('Edit document'),
                    ),
                    TextButton(
                      onPressed: () async {
                        if (await confirm(
                          context,
                          'Remove sample?',
                          'This removes the document from your local library.',
                          'Remove',
                        )) {
                          await w.change((data) {
                            (data['documents'] as List).removeWhere(
                              (e) => e['id'] == d['id'],
                            );
                            for (final plan in (data['plans'] as Json).values) {
                              for (final item in rows(
                                plan,
                                'items',
                              ).where((i) => i['documentId'] == d['id'])) {
                                item.remove('documentId');
                              }
                            }
                          });
                        }
                      },
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SectionTitle('Outstanding checklist items'),
        if (needed.isEmpty)
          const Text(
            'No outstanding items. Track a benefit to start a preparation list.',
          ),
        for (final entry in needed)
          ListTile(
            title: Text(entry.item['name']),
            subtitle: Text('${entry.scheme.title} · ${entry.item['status']}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(entry.scheme),
          ),
      ],
    );
  }
}

class CalendarView extends StatelessWidget {
  const CalendarView(this.w, {super.key});
  final Workspace w;
  @override
  Widget build(BuildContext context) => PageBody(
    'Calendar',
    'Your own deadlines, renewals and follow-ups. Dates entered here are personal reminders.',
    [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => editDate(context, w),
          icon: const Icon(Icons.add),
          label: const Text('Add a date'),
        ),
      ),
      const SizedBox(height: 14),
      if (w.dates.isEmpty)
        const Panel(
          child: Text(
            'Your calendar is empty. Add a date from a letter or set a day to check your application.',
          ),
        ),
      for (final d in sortedDates(w))
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusLabel(
                d['done'] == true ? 'Completed' : dateLabel(context, d['date']),
              ),
              SectionTitle(d['name']),
              Text(
                '${d['type']} · ${schemeName(d['benefit'])} · Manually entered',
              ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => editDate(context, w, existing: d),
                    child: const Text('Edit date'),
                  ),
                  TextButton(
                    onPressed: () => w.change(
                      (data) => rows(data, 'dates').firstWhere(
                        (e) => e['id'] == d['id'],
                      )['done'] = d['done'] != true,
                    ),
                    child: Text(d['done'] == true ? 'Reopen' : 'Mark complete'),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (await confirm(
                        context,
                        'Remove date?',
                        'This removes this personal reminder.',
                        'Remove',
                      )) {
                        await w.change(
                          (data) => (data['dates'] as List).removeWhere(
                            (e) => e['id'] == d['id'],
                          ),
                        );
                      }
                    },
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}
