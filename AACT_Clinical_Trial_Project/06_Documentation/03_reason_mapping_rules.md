# Drop-reason mapping: categories and decision rules

Raw reason labels (782 distinct, interventional Type 2 diabetes trials, `Overall Study` period) are mapped to 13 final categories.
Mapping file: `03_reason_mapping_reviewed.csv` (`final_category` = `standard_category` if filled, otherwise `suggested_category`).

## Categories

| Group | Category | Meaning | Typical labels |
|---|---|---|---|
| Safety & efficacy | Adverse event / safety | Adverse events, side effects, intolerance, safety or laboratory findings, hypoglycaemia | adverse event, safety, hypoglycemic event |
| Safety & efficacy | Lack of efficacy / progression | Insufficient glycaemic control, disease progression, rescue therapy, protocol-defined glycaemic discontinuation | lack of efficacy, hyperglycemic rescue, inadequate glycaemic control |
| Safety & efficacy | Death | Death of the participant | death |
| Safety & efficacy | Pregnancy | Pregnancy | pregnancy |
| Participant-driven | Withdrawal by subject | The participant chose to stop (consent withdrawn, refusal, own request) | withdrawal by subject, withdrew treatment |
| Participant-driven | Personal / logistical | Personal circumstances: moving, travel, work, family, insurance | patient moved, work related reasons |
| Participant-driven | Lost to follow-up | Participant could not be contacted or did not return | lost to follow-up, missing follow-up information |
| Clinician & protocol | Physician / investigator decision | Clinician-initiated stop without a stated safety event or protocol criterion | physician decision, withdrawal by investigator |
| Clinician & protocol | Protocol violation / eligibility | Non-compliance, ineligibility, enrolment errors, missed visits, prohibited medication, protocol-specified withdrawal criteria | protocol violation, entry criteria not met, screen failure |
| Clinician & protocol | Not treated after randomisation | Randomised but never received study treatment | not treated, randomized but not treated |
| Study-level | Study / sponsor / administrative | Study- or site-level decisions and disruptions: termination, site closure, COVID-19, data or administrative problems | study terminated by sponsor, site closed |
| Unclassified | Other / unspecified | Generic "other" or labels that name no mechanism | other, unclassified, various |
| Unclassified | Reason not reported | No reason recorded, or drop-outs without any reason row (derived in notebook 04) | reason not specified |

## Decision rules for ambiguous labels
1. **Classify by the stated trigger.** If a label names a clinical trigger together with who decided, the trigger wins
   (e.g. *"inv decision, hba1c not controlled"* -> Lack of efficacy, consistent with *"high plasma glucose ...; investigator decision to withdraw participant"*).
2. **Do not read in a mechanism the label does not state.** Labels without a mechanism go to *Other / unspecified*.
3. **External disruptions of study conduct** (COVID-19, site closure, sponsor decisions) go to *Study / sponsor / administrative*, not to participant-driven reasons.
4. **A participant with data available is not "lost".** A missed final visit with data still collected is visit non-adherence (*Protocol violation / eligibility*), not *Lost to follow-up*.
5. **Protocol-defined withdrawal criteria** are *Protocol violation / eligibility*, unless the criterion is a glycaemic threshold (-> *Lack of efficacy*) or a safety laboratory threshold (-> *Adverse event / safety*).
6. **Negations are removed before matching** ("not due to AE" must not become *Adverse event*).

## Limits
- Rule-based suggestions for all labels; all 306 flagged labels were reviewed one by one, the rest were scanned. Mapping accuracy is estimated from a 40-label spot-check (20 high-frequency, 20 long-tail).
- Labels are judged from their text alone, not from the trial records. Ambiguous labels are covered by the rules above.
- Shares should be reported by reason rows and by trials; participant-weighted shares are dominated by a few very large trials.
