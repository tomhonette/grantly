# Grantly

Grantly is the Maastricht University BCS3220 Flutter prototype for people who are new to the Netherlands. Its first audience is English-speaking international workers. Students, including people who both work and study, can also explore the catalogue.

## Launch

Open this directory as the Flutter project in Android Studio, select Chrome or a simulator, and run `lib/main.dart`. From a terminal in this directory:

```sh
flutter pub get
flutter run -d chrome --web-port 7357
```

Use the same browser and port when returning to a saved web workspace. For iOS, start Simulator and select the iPhone in Android Studio, or use its device ID with `flutter run -d`. If CocoaPods reports an ASCII encoding error, use `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 flutter run -d <device-id>`.

## Pitch video Demo Mode

Run `flutter run -d chrome --web-port 7357`, then open `http://localhost:7357/demo`, or select **Open pitch Demo Mode** on the normal landing page. Demo Mode is a separate, disposable in-memory workspace. **Reset** replays it; closing the route returns to the normal app. Demo interactions never read or write local accounts or the saved guest workspace.

Suggested 40-second recording sequence at 1920×1080:

1. **0–5 s — Introduction:** Grantly value proposition; select **Get Started**.
2. **5–15 s — Your profile:** Show the preloaded fictional international resident, employment, housing, insurance and illustrative income; select **Show my possible benefits**. The answers can also be changed.
3. **15–25 s — Your matches:** Show preliminary Zorgtoeslag and Huurtoeslag cards, explanations and recommended next action. Open a card if time allows.
4. **25–33 s — Documents & tasks:** Show ready and missing checklist items, application status selectors and the illustrative follow-up date.
5. **33–40 s — Test evidence:** Show the T-01 panel and its participant-estimate disclaimer.

Use the persistent **Next**, **Back**, step chips and **Reset** controls to navigate while recording. The income and reminder date are illustrative; the demo does not calculate an award amount or submit an application. The T-01 wording is reproduced exactly as supplied for this pitch.

## Demonstration

1. Select **Open my workspace** for a local guest workspace, or **Use a local account** for a separate profile. Use fictional details for demonstrations.
2. Complete the profile as an employed adult living in the Netherlands with Dutch health insurance. Choose whether you rent and, when prompted, describe the home.
3. Open **Discover**. Compare the explanations for healthcare allowance, rent allowance and student finance. Open the official conditions from a benefit card. Edit the profile to **Working and studying** to see the DUO assessment change.
4. Open a benefit and select **Track this benefit**. Change its application status and a checklist item, or add your own item. **My applications** shows the status history.
5. In **Documents**, choose **Add sample document**, select a bundled synthetic file, give it a category and assign it to a benefit. Open **View sample** to inspect its contents. From that benefit’s checklist, **Link library document** connects the item and document so their status updates together.
6. Add a manual deadline, renewal or follow-up in **Calendar**. The dashboard can show your next unfinished date. Open **Understand Dutch paperwork** in Documents for predefined examples.
7. Sign out, then reopen the same guest workspace or local account to check persistence. **Profile → Delete local workspace** removes that workspace’s local records.

## Product and research scope

The original Money Pilot project provided local signup/login, five support listings, search, saved plans and binary document readiness. Grantly keeps the package and application identifiers, native account file, login compatibility, catalogue and search. Existing tracked schemes and ready items carry forward. Older profiles confirm the new questions before using the updated dashboard.

The Venture Blueprint and all five named evidence CSV files were read. The course’s practice-scheduling examples were excluded. The €2.99/month figure is the team's proposed price. Billing and subscription activation are outside this prototype.

| Experiment | Participant task | Observer records |
| --- | --- | --- |
| E-01 checklist research | Compare a scheme’s labelled preparation items with the linked agency page for a specific case. Record which evidence is conditional, missing or unnecessary. | Source, case, date and disagreements. A checked item records personal progress only. |
| E-02 profiling | Use a fresh workspace. Start timing at the first profile question, stop at the dashboard, then compare the saved profile to the participant’s intended answers. | Elapsed time and profile correctness. The planned threshold is four of five under two minutes with correct profiling. |
| E-03 document organisation | Starting in Documents, add each of the five synthetic files, categorise it and assign a benefit. | Time to discover the action and attempts per file using the experiment card’s definition. This tests the simulated upload interaction. |
| E-04 discovery | Start with a fresh local account, enter work/study details and identify a relevant benefit with its reason. Repeat a comparable task on the official site. | Time from account creation to discovery and the identified scheme for each route. |

The team can time these tasks externally. No participant analytics, consent records, interview content or experiment results are generated by Grantly.

## Sources and limitations

The catalogue and explainable screening rules are in `lib/catalog.dart`. The source links are available inside the app:

- [Healthcare benefit conditions](https://www.belastingdienst.nl/wps/wcm/connect/bldcontenten/belastingdienst/individuals/benefits/moving_to_the_netherlands/i_have_dutch_healthcare_insurance/) and [rent benefit conditions](https://www.belastingdienst.nl/wps/wcm/connect/bldcontenten/belastingdienst/individuals/benefits/moving_to_the_netherlands/i_live_in_a_rented_house/).
- [Allowance applications, claim-year dates and exceptions](https://www.belastingdienst.nl/wps/wcm/connect/bldcontenten/belastingdienst/individuals/benefits/how_do_benefits_work/i_want_to_apply_for_a_benefit/i_want_to_apply_for_a_benefit).
- [DUO eligibility](https://duo.nl/particulier/student-finance/eligibility.jsp), [application instructions](https://www.duo.nl/particulier/student-finance/apply.jsp) and [route-specific evidence](https://www.duo.nl/particulier/student-finance-citizens-eu-eer-switzerland-or-uk/supporting-documents.jsp).
- [SVB child benefit](https://www.svb.nl/en/child-benefit/what-is-child-benefit/what-is-child-benefit) and the [municipal directory](https://organisaties.overheid.nl/gemeenten/).

Matching is an initial screen. Final eligibility, current income and asset limits, residence or nationality exceptions, household composition, housing exceptions, DUO enrolment routes and individual evidence requirements must be checked with the agency for the relevant period. Municipal support is a directory entry. Suggested checklists do not represent mandatory uploads. Grantly records user-managed progress, dates and decisions.

The document library references five bundled teaching files. Only metadata and user-entered labels are stored. Native accounts and plans use the prototype's local JSON file. Web uses browser local storage. Neither provides a production document vault or cross-device sync. The language guide contains predefined examples. Reminders appear inside the app. English is the available interface language. Flutter localization resources for onboarding and navigation are in `lib/l10n`.

## Verification

```sh
flutter analyze
flutter test
flutter test --platform chrome
flutter test -d <simulator-id> integration_test/local_workspace_test.dart
flutter build web --no-web-resources-cdn
```

The suite covers profile changes, uncertain matches, legacy records, failed saves, navigation at phone and desktop sizes, checklist and document status, all five sample registrations, deadlines, language help and local deletion. Chrome also exercises browser storage. The simulator integration test uses a temporary synthetic account and removes it after the run.
