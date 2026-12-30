# Why do participants leave clinical trials?
**A participant-retention funnel analysis of Type 2 diabetes trials (ClinicalTrials.gov / AACT)**

SQL Server | Python (pandas) | Power BI + Deneb (Vega-Lite)

![Overview](images/01_overview.jpg)

## The question
When people join a clinical trial, how many stay until the end, and why do the others leave? Retention matters because every participant who leaves weakens a trial's result and wastes the time of everyone who stayed.

## What I found (1,454 trials, 724,273 participants)
- **About 9 in 10 participants stay.** Pooled stay rate 90.3%; the typical trial keeps 90.9%. 53% of trials keep at least 9 in 10 people.
- **The 10% who leave:** 42% leave by their own decision, 24% because of side effects or treatment not working, 12% for doctor or study-rule reasons, 4% because the study changed, and 18% have another reason or none recorded (10% of leavers have no recorded reason).
- **Trial length matters:** the typical trial keeps 94% of participants when it runs under a year and 88% after three years, then levels off. Counted by participants, the longest trials look better (94% at 60+ months), because a few very large outcome trials sit there.
- **The weak spot:** long Phase 2 trials (24+ months) keep only 82% of participants (44 trials).
- **Sponsor type barely matters**; trial size shows no consistent pattern.
- **Placebo vs active arm** (499 trials with both): active arm kept more people in 239 trials, placebo in 200, equal in 60. Sign test p = 0.070: no clear difference.
- **The headline is stable:** 87% to 91% under every reasonable choice. Without my data exclusions it would read 85.7%.

| Dashboard page | Question it answers |
|---|---|
| Overview | How many stay, and why do the others leave? |
| Drivers | What changes the stay rate? |
| Robustness | How far can the headline be trusted? |

![Drivers](images/02_drivers.jpg)
![Robustness](images/03_robustness.jpg)

## Data
- Source: AACT (Aggregate Analysis of ClinicalTrials.gov), snapshot 2026-11-17, flat files. **No raw data is stored in this repository** (about 16 GB); see "How to reproduce".
- Cohort: 10,861 Type 2 diabetes trials (exact MeSH term, or a condition text with a diabetes stem plus type 2 / T2DM; prediabetes, diabetes insipidus and mixed type 1/2 wording excluded). Of these, **1,935** have participant-flow data, **1,596** have an "Overall Study" period and **1,493** are interventional (817,867 participants started). `06_Documentation/03_analysis_population_waterfall.csv` has every step.
- Analysis population: **1,454 trials, 724,273 participants** after three documented exclusions (below).

## Method
1. **Python (notebooks 01-04):** audit of the raw files, cohort definition, participant-flow grain (one row per trial group), mapping of 782 free-text drop-out reason labels into 13 categories and 5 groups, export of five clean tables.
2. **SQL Server (scripts 01-15):** staging and typed tables, 11 data-quality checks, views for the analysis, sensitivity scenarios, outlier checks, Power BI views.
3. **Power BI:** three-page dashboard; custom visuals built with Deneb (Vega-Lite) for the dot chart, heat map, range plot, scatter and sensitivity chart.

## Key decisions (what I did and why)
| Decision | Why |
|---|---|
| Interventional trials only, "Overall Study" period only | observational studies have no comparable drop-out concept; later periods double count participants |
| Removed 4,281 reason rows with a count of 0 (about 31% of raw reason rows) | they carry no participants and inflate trial-level percentages |
| For every group, reasons are forced to add up to the number who dropped; the gap becomes "Reason not reported" | 10.3% of leavers have no recorded reason; this is shown, not hidden |
| Excluded 6 trials whose flow is not counted in participants (units such as visits or lesions) | stay rates would be meaningless |
| Excluded 32 administratively terminated trials (50%+ of participants stopped by study or sponsor decision) | participants did not choose to leave; counting them as drop-outs measures sponsor decisions, not retention. Shown as a sensitivity case (89.9%) |
| Excluded 1 outreach-messaging trial (NCT05315908: 9,120 started, 37 completed) | "completion" is not a retention measure for it |
| Duration bands are computed from the registry's actual duration | see data-quality notes |

### Sensitivity analysis (pooled stay rate)
| Scenario | Stay rate |
|---|---|
| Headline: primary population | 90.3% |
| Administrative stops counted as drop-outs | 89.9% |
| Without trials that also list type 1 diabetes | 90.2% |
| Only trials started after 2005 | 90.7% |
| Without the 5 / 10 / 20 / 50 largest trials | 89.1 / 88.3 / 87.2 / 87.1% |
| No exclusions at all (1,493 trials, crude) | 85.7% |

## Data-quality notes
- **Check of the reason mapping:** a sample of 40 labels (20 most used, 20 rare) was reviewed with an AI assistant: 37 clearly correct, 3 judgement calls (explained in `06_Documentation/03_reason_mapping_qa_sample.csv`), 0 wrong. A full manual audit of all 782 labels was not done.
- **A load error caught by a plausibility check.** A trial appeared to last 103 years. The cause: SQL Server's `BULK INSERT` maps CSV columns by position, and pandas had returned two numeric columns (actual duration and number of facilities) in a different order, so they were swapped. I fixed the export (the column order is now fixed explicitly) and added automatic checks to the notebook (duration band must match duration) and a verification script (`sql/15_verify_dim_trial_alignment.sql`). The dashboard results were not affected, because they use a separately derived duration band.

## Limitations
- Only trials with posted results are included (about 18% of registered trials), so results may not represent all trials.
- Participant flow is group-level: I can describe how many left and the stated reason, not who they were.
- Arm type (placebo or active) is read from the group title with a rule-based approach; factorial titles use a stricter rule.
- Reason mapping is partly rule-based (13 categories); the 40-label check is a sample, not a full audit.
- A few very large trials carry much of the weight (the 50 largest hold 48.5% of all participants); the dashboard shows both pooled and per-trial views.
- These are associations, not causes: for example Phase 1 trials are short, so phase and length cannot be separated.

## Repository layout
```
AACT_Clinical_Trial_Project/
|- README.md
|- LICENSE
|- images/                    dashboard screenshots used in this README
|- 01_Raw_Data/               empty here: how to download the AACT files (README inside)
|- 02_Processed_Data/final/   the five clean CSV tables written by notebook 04
|- 03_SQL_Scripts/            SQL Server scripts 01-15 (README with run order)
|- 04_Python_Notebooks/       notebooks 01-04
|- 05_PowerBI/                AACT_Retention_Funnel.pbix, colour theme, Deneb_Specs_final.md
|- 06_Documentation/          cohort and table definitions, reason mapping, QA sample, data-quality log
```

### Notebooks
| Notebook | What it does |
|---|---|
| `01_AACT_Raw_Data_Audit` | checks the 15 raw files against the AACT data dictionary |
| `02_AACT_Cohort_and_Funnel_Grain` | defines the Type 2 diabetes cohort and the funnel grain (one row per trial group) |
| `03_AACT_Analysis_Population_and_Reason_Mapping` | analysis population and the mapping of 782 reason labels into 13 categories |
| `04_AACT_Final_Funnel_Tables` | builds and checks the five final tables |

## How to reproduce
1. Download the AACT flat-file export (snapshot used: 2026-11-17) into `01_Raw_Data/`; see `01_Raw_Data/README.md` for the 15 tables needed.
2. Run notebooks 01 to 04 (Python 3, pandas); the last one writes five CSV files to `02_Processed_Data/final/`. (The five finished CSV files are included in this repository, so you can skip steps 1 and 2 and go straight to SQL Server.)
3. In SQL Server run scripts 01 to 15 in order. Script 02 needs the folder path of the CSV files (edit `@folder`; the SQL Server service account must be able to read it).
4. Open `05_PowerBI/AACT_Retention_Funnel.pbix`, point the data source at your SQL Server instance and refresh. Install the free Deneb visual from AppSource if prompted.

## Author
Prasobh R, Data Analyst, Kochi, India.
Data: AACT / ClinicalTrials.gov (public data). This is a portfolio project; it is not medical advice.
