import 'package:flutter/material.dart';

typedef Json = Map<String, dynamic>;
const benefitRoot =
    'https://www.belastingdienst.nl/wps/wcm/connect/bldcontenten/belastingdienst/individuals/benefits/';
const toeslagenApply =
    '${benefitRoot}how_do_benefits_work/i_want_to_apply_for_a_benefit/i_want_to_apply_for_a_benefit';
const duoDocuments =
    'https://www.duo.nl/particulier/student-finance-citizens-eu-eer-switzerland-or-uk/supporting-documents.jsp';
const allowanceTiming =
    'For benefit year 2026, the usual application deadline is 31 December 2027. Tax filing extensions can change this. Report relevant changes while receiving the benefit.';
const documentStates = [
  'Not started',
  'To obtain',
  'Ready',
  'Submitted',
  'Needs updating',
];
const applicationStates = [
  'Not started',
  'Preparing documents',
  'Ready to apply',
  'Submitted',
  'Awaiting response',
  'Approved',
  'Rejected',
];
const categories = [
  'Employment',
  'Income',
  'Housing',
  'Health insurance',
  'Education',
  'Other',
];
const samples = {
  'Employment agreement': 'Employment',
  'Monthly payslip': 'Income',
  'Rental agreement': 'Housing',
  'Insurance policy': 'Health insurance',
  'Enrolment letter': 'Education',
};

class Support {
  const Support(
    this.id,
    this.title,
    this.dutch,
    this.subtitle,
    this.icon,
    this.docs,
    this.check,
    this.agency,
    this.source,
    this.apply,
    this.process,
    this.timing,
  );
  final String id,
      title,
      dutch,
      subtitle,
      check,
      agency,
      source,
      apply,
      process,
      timing;
  final IconData icon;
  final List<String> docs;
}

const supports = [
  Support(
    'health',
    'Healthcare allowance',
    'Zorgtoeslag',
    'Help with the cost of Dutch health insurance.',
    Icons.favorite_outline,
    ['Health insurance policy', 'Income information', 'Residence permit'],
    'Check income and assets for the claim year, any benefit partner and the rules for your residence or cross-border situation.',
    'Dienst Toeslagen',
    '${benefitRoot}moving_to_the_netherlands/i_have_dutch_healthcare_insurance/',
    toeslagenApply,
    'Check the conditions with Dienst Toeslagen, then follow its instructions for Mijn toeslagen.',
    allowanceTiming,
  ),
  Support(
    'rent',
    'Rent allowance',
    'Huurtoeslag',
    'Support towards the rent on a qualifying home.',
    Icons.home_outlined,
    ['Rental contract', 'Rent breakdown', 'Income information'],
    'Confirm the type of home, rental agreement, registration, household income, assets and residence conditions for your claim year.',
    'Dienst Toeslagen',
    '${benefitRoot}moving_to_the_netherlands/i_live_in_a_rented_house/',
    toeslagenApply,
    'Check your home and household against the official conditions. Apply through Mijn toeslagen.',
    allowanceTiming,
  ),
  Support(
    'study',
    'Student finance',
    'Studiefinanciering',
    'Explore DUO grants, loans and the student travel product.',
    Icons.school_outlined,
    ['Proof of enrollment', 'Identity document', 'Work or residence details'],
    'Check your age, course, enrolment type and nationality or residence route with DUO. Working students may need additional evidence.',
    'DUO',
    'https://duo.nl/particulier/student-finance/eligibility.jsp',
    'https://www.duo.nl/particulier/student-finance/apply.jsp',
    'Use DUO’s eligibility guide, choose the components you need and follow the instructions for Mijn DUO.',
    'If your award has a fixed term, check the end date in Mijn DUO and its instructions for an extension.',
  ),
  Support(
    'child',
    'Child benefit',
    'Kinderbijslag',
    'Help with the cost of raising a child.',
    Icons.child_care_outlined,
    ['Child registration', 'Identity document', 'Bank account'],
    'Check the child’s age, care arrangements and whether you are insured under the Dutch child benefit scheme.',
    'SVB',
    'https://www.svb.nl/en/child-benefit/what-is-child-benefit/what-is-child-benefit',
    'https://www.svb.nl/en/child-benefit/how-to-claim-dutch-child-benefit/applying-for-child-benefit',
    'Follow SVB’s instructions for your situation. Check Mijn SVB for correspondence.',
    'Use the dates in your own SVB correspondence.',
  ),
  Support(
    'local',
    'Municipal support',
    'Gemeentelijke regelingen',
    'A starting point for exploring support from your own municipality.',
    Icons.location_city_outlined,
    ['Municipality registration', 'Income information'],
    'Schemes and application routes depend on your municipality. Identify a local scheme before assessing eligibility.',
    'Government of the Netherlands',
    'https://www.government.nl/topics/municipalities',
    'https://organisaties.overheid.nl/gemeenten/',
    'Find your municipality, then check its website for local financial assistance and application instructions.',
    'Check the dates for the specific scheme with your municipality.',
  ),
];

enum Fit {
  potential('Potentially eligible'),
  unknown('More information needed'),
  unlikely('Likely ineligible');

  const Fit(this.label);
  final String label;
}

typedef Assessment = ({Fit fit, String reason});
Assessment assess(Support s, Json p) {
  Assessment result(Fit fit, String reason) => (fit: fit, reason: reason);
  switch (s.id) {
    case 'health':
      if (p['adult'] == 'No') {
        return result(
          Fit.unlikely,
          'You said you are under 18. The usual healthcare allowance starts at 18.',
        );
      }
      if (p['resident'] != 'Yes') {
        return result(
          Fit.unknown,
          'Residence or cross-border arrangements need a separate check.',
        );
      }
      if (p['insured'] == 'No') {
        return result(
          Fit.unlikely,
          'You said you do not have Dutch health insurance.',
        );
      }
      if (p['adult'] != 'Yes' || p['insured'] != 'Yes') {
        return result(
          Fit.unknown,
          'Confirm whether you are 18 or over and have Dutch health insurance.',
        );
      }
      return result(
        Fit.potential,
        'You live in the Netherlands, are 18 or over and have Dutch health insurance.',
      );
    case 'rent':
      if (p['resident'] == 'No' || p['rents'] == 'No') {
        return result(
          Fit.unlikely,
          'Your answers do not indicate that you rent your home in the Netherlands.',
        );
      }
      if (p['resident'] != 'Yes' || p['rents'] != 'Yes') {
        return result(
          Fit.unknown,
          'Confirm that you live in the Netherlands and rent your home.',
        );
      }
      if (p['adult'] != 'Yes' || p['home'] != 'Yes') {
        return result(
          Fit.unknown,
          'Age or the type of rental home needs checking. Exceptions exist for some homes and households.',
        );
      }
      return result(
        Fit.potential,
        'You are an adult renting a self-contained home in the Netherlands.',
      );
    case 'study':
      if (['Studying', 'Working and studying'].contains(p['activity'])) {
        return result(
          Fit.potential,
          'You said you are studying. DUO checks your enrolment and personal route.',
        );
      }
      if (p['activity'] == null || p['activity'] == 'Not sure') {
        return result(
          Fit.unknown,
          'Confirm whether you are studying or planning to enrol.',
        );
      }
      return result(
        Fit.unlikely,
        'Your current work or study answer does not indicate enrolment.',
      );
    case 'child':
      if (p['children'] == 'Yes') {
        return result(
          Fit.potential,
          'You care for a child under 18. SVB checks the insurance and care conditions.',
        );
      }
      if (p['children'] == 'No') {
        return result(
          Fit.unlikely,
          'You said you do not care for a child under 18.',
        );
      }
      return result(
        Fit.unknown,
        'Confirm whether you care for a child under 18.',
      );
    default:
      return result(
        Fit.unknown,
        'Local support varies by municipality. This listing is a directory.',
      );
  }
}

const glossary = [
  (
    'Beschikking',
    'Decision letter',
    'A formal decision about your case. Check the period, outcome and any response date in the actual letter.',
  ),
  (
    'Toetsingsinkomen',
    'Income used for benefits',
    'The income figure Dienst Toeslagen uses to assess an allowance. Check the official calculation for your situation.',
  ),
  (
    'Huurovereenkomst',
    'Rental agreement',
    'The agreement between a tenant and landlord describing the rental arrangement.',
  ),
  (
    'Loonstrook',
    'Payslip',
    'A statement from an employer showing pay and deductions for a pay period.',
  ),
  (
    'Inschrijfbewijs',
    'Proof of enrolment',
    'A document confirming registration, for example with an educational institution.',
  ),
];
