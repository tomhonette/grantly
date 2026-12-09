import 'package:flutter/material.dart';
import 'catalog.dart';
import 'ui.dart';

class LanguageGuide extends StatelessWidget {
  const LanguageGuide({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dutch language guide')),
    body: SafeArea(
      child: PageBody(
        'Understand a document',
        'Prewritten English explanations for common terms. Choose a term to see what it means.',
        [
          for (final g in glossary)
            Panel(
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(g.$1),
                subtitle: Text(g.$2),
                children: [
                  Align(alignment: Alignment.centerLeft, child: Text(g.$3)),
                ],
              ),
            ),
          const SectionTitle('Example letter'),
          const Panel(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Wij hebben uw aanvraag ontvangen.'),
              subtitle: Text('Synthetic example · Show explanation'),
              children: [
                Text(
                  '“We have received your application.” This acknowledges receipt. A decision may follow in a separate letter.',
                ),
              ],
            ),
          ),
          const Text(
            'This demonstration covers the examples shown. Check the issuing agency for the meaning of your own letter.',
          ),
        ],
      ),
    ),
  );
}
