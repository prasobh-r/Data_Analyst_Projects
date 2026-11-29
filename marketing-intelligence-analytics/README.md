# Marketing Data Quality & Customer Intelligence

![SQL Server](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-Dashboard-F2C811?logo=powerbi&logoColor=black)
![Validation](https://img.shields.io/static/v1?label=Validation&message=18%20of%2018%20checks%20pass&color=2e8b57)
![Data](https://img.shields.io/static/v1?label=Data&message=2240%20customers&color=1f6f8b)

> A messy marketing dataset cleaned with every decision logged and proven by 18 automated checks. Then: **Champion and Loyal customers (45.7% of customers) bring 83.2% of revenue**, and **Campaign 2 was accepted by 1.32% of customers against 6.48% for Campaign 1**.

![Power BI dashboard: who drives revenue and which campaign underperformed](docs/dashboard.png)

Interactive file: [`dashboard/Marketing_Intelligence.pbix`](dashboard/Marketing_Intelligence.pbix) (Power BI Desktop). Built on two SQL views from `sql/06_powerbi_views.sql`; the Country slicer filters every visual and subtitle. The charts use the free [Deneb](https://deneb-viz.github.io/) custom visual (Vega-Lite); Power BI Desktop offers to install it when you open the file.

## TL;DR for a busy reader

| Question | Answer |
|---|---|
| Who drives revenue? | **Champion + Loyal customers: 45.7% of customers, 83.2% of revenue.** Partly built in, since spend is one of the RFM inputs (see [Limitations](#limitations)). |
| Which campaign underperformed? | **Campaign 2: 1.32% acceptance** vs 6.48% for Campaign 1 (McNemar chi-square 86.5, p < 0.001, same customers). |
| Who responds to the latest campaign? | Champions accept at **34.0%**, At Risk customers at **4.4%**. |
| Where is the money? | 827 customers (37.7%) make 80% of revenue. Wine is about half of all spend. |
| Is the data trustworthy? | 2,240 raw rows, 47 suspected duplicates removed, 2,240 = 2,193 + 47 reconciled, **18/18 validation checks pass**, raw table never modified. |

**Recommended actions** (hypotheses to test, since the data cannot show cause): protect Champion and Loyal customers before broad discounting; review Campaign 2's targeting and offer before reuse; use RFM as a targeting filter and A/B test it; give At Risk customers a low-cost win-back only.

**Stack:** SQL Server (T-SQL: CTEs, window functions, `CROSS APPLY`, dynamic SQL, star schema) · Power BI (DAX measures, dynamic subtitles, Deneb custom visuals)

**Contents:** [What this project shows](#what-this-project-shows) · [Dashboard](#dashboard) · [How to run](#how-to-run) · [Business problem](#business-problem) · [Data source](#data-source) · [Profiling and cleaning](#profiling-and-cleaning) · [Validation](#validation-18-checks-all-pass) · [Data model](#data-model) · [Key findings](#key-findings) · [Recommendations](#recommendations-hypotheses-to-test) · [Limitations](#limitations) · [More screenshots](#more-screenshots)

## What this project shows

- **Data quality as a process:** profiling, 7 logged cleaning rules, a rejected-rows table and 18 validation checks. The raw table is never changed.
- **BI delivery:** a one-page Power BI dashboard (DAX measures, dynamic subtitles) built on SQL views, with every number reconciled to the SQL results.
- **SQL depth:** CTEs, window functions, `CROSS APPLY` unpivot, dynamic SQL, a star schema with keys, and McNemar's paired test written in T-SQL.

## Dashboard

One page, five panels, all driven by the Country slicer (click a country; click it again, or "Select all", to reset). Every number was checked against the SQL results for the full dataset and for Spain.

- **Revenue is concentrated:** cumulative revenue against customers ranked by spend; 827 customers (37.7%) make 80% of revenue.
- **Higher-value segments respond more:** final-campaign acceptance by RFM segment (bubble size = customers). Spend is an RFM input, so the response gap is the finding, not the spend axis.
- **Campaign 2 stands out:** acceptance by campaign, with the gap to Campaign 1 (+113 accepters, assuming the same customers were contacted, which the data does not confirm).
- **Segment scorecard:** customers, average spend, share of revenue and final-campaign acceptance for the five segments.
- **Footer:** association, not cause; no cost or targeting data; cleaning reconciliation (2,240 = 2,193 + 47) and the 18/18 validation result.

## Repository layout

```
.
├── sql/
│   ├── 01_data_profiling.sql        # read-only checks on the raw table
│   ├── 02_data_cleaning.sql         # cleaned table, rejected rows, cleaning log
│   ├── 03_data_validation.sql       # 18 PASS/FAIL checks + before/after summary
│   ├── 04_star_schema_and_rfm.sql   # star schema, RFM, sensitivity check
│   ├── 05_campaign_analysis.sql     # campaigns, segments, channels, categories, countries
│   └── 06_powerbi_views.sql         # two views that feed the Power BI dashboard
├── dashboard/                       # Power BI file (.pbix), theme and a backup of the Deneb chart specs
├── data/                            # source CSV and data dictionary
├── docs/                            # ER diagram, dashboard image, analysis notes
├── screenshots/                     # SQL Server query output for every step
└── README.md
```

## How to run

1. In SSMS, create the database: `CREATE DATABASE MarketingIntelligence;`
2. Import `data/marketing_data.csv` (right-click the database, Tasks, Import Flat File). This creates the raw table `marketing_data`. Confirm with `SELECT COUNT(*) FROM marketing_data` (2,240 rows).
3. Run the scripts in `sql/` in order. Each can be re-run, and none modifies `marketing_data`.
4. Optional: open `dashboard/Marketing_Intelligence.pbix` in Power BI Desktop (it holds a data snapshot; to refresh, point it at your `MarketingIntelligence` database). The charts use the free Deneb visual, which Power BI Desktop offers to install on first open.

Requires SQL Server 2017 or later (`STRING_AGG`). Column definitions: `data/data_dictionary.csv`.

## Business problem

A retail marketing team wants to know which customers are worth targeting and which campaigns underperformed. Before any analysis, the data has to be trustworthy, so the project first profiles and cleans the data with documented decisions, then answers the business questions on the cleaned data.

## Data source

- **Dataset:** Marketing Campaign (Jack Daoud), hosted by [Maven Analytics](https://mavenanalytics.io/data-playground/marketing-campaign-results). Check the source's terms before reusing the CSV.
- **Size:** 2,240 customer records, 28 fields, enrolment dates 2012-07-30 to 2014-06-29.
- **Contents:** demographics, 2-year spend by product category, purchase counts by channel, acceptance of 6 campaigns.
- **Gaps in the data:**
  - No campaign cost data, so ROI and CAC are not calculated.
  - The data does not say who was sent each campaign, so "acceptance rate" = accepted / all customers, not a true conversion rate.
  - Currency is not stated, so amounts are shown as currency units.

## Profiling and cleaning

| Raw-data issue found | Rows | Action |
|---|---|---|
| Suspected duplicates (identical in all attributes except ID) | 47 | Excluded (lowest ID kept), retained in `marketing_rejected` |
| Birth year before 1920 (1893, 1899, 1900) | 3 | Year set to NULL, row kept, flagged |
| Income 666,666 (next highest 162,397) | 1 | Set to NULL, row kept, flagged |
| Missing income | 24 | Left NULL, not imputed, flagged |
| Marital status "Alone" | 3 | Relabelled "Single" |
| Marital status "YOLO" / "Absurd" | 4 | Relabelled "Unknown" |
| Spend recorded with zero purchases | 6 | Kept, flagged, values unchanged |

Rules for duplicates, birth year, the income outlier and "Alone" are **analyst decisions the data cannot prove**. The 1920 limit is a review threshold I chose. Rows are kept wherever possible because age and income are not used in the RFM or campaign analysis.

**Missing income is not random across countries.** It is concentrated in Australia (13 of 160 customers, 8.1%); a permutation test that allows for picking the highest country out of all with 100+ customers gives p < 0.001. The test shows the pattern, not its cause, which is why income is flagged and not imputed with one overall value. Test details: [docs/analysis_notes.md](docs/analysis_notes.md#missing-income-by-country).

![Cleaning log](screenshots/02_cleaning_log.png)

## Validation: 18 checks, all PASS

Row reconciliation (2,240 = 2,193 + 47), spend and campaign acceptances reconcile to the raw table, no duplicates remain, untouched columns are identical to raw, and income and birth-year checks use NULL-aware comparisons so a value wrongly turned into NULL would be caught.

![Validation results](screenshots/03_validation_results.png)

| Metric | Raw | Cleaned |
|---|---|---|
| Rows | 2,240 | 2,193 |
| Suspected duplicate rows | 47 | 0 |
| Birth years before 1920 | 3 | 0 |
| Income = NULL | 24 | 25 |
| Maximum income | 666,666 | 162,397 |
| Average income | 52,247 | 52,001 |
| Distinct marital labels | 8 | 6 |
| Total spend | 1,356,988 | 1,329,690 |
| Average spend per customer | 605.80 | 606.33 |

## Data model

Star schema built from the cleaned table: `DimCustomer`, `FactPurchases` (one aggregated row per customer, not transactions) and `FactCampaignResponse` (one row per customer per campaign, 13,158 rows). See [docs/er_diagram.md](docs/er_diagram.md).

## Key findings

### RFM segments

Scored with `NTILE(5)` and a deterministic tie-breaker. Segment cut-offs on the 3 to 15 total are analyst-chosen.

| Segment | Customers | Avg spend | % of revenue | Final-campaign acceptance |
|---|---|---|---|---|
| Champion | 329 (15.0%) | 1,336.20 | 33.06% | 34.04% |
| Loyal Customer | 673 (30.7%) | 991.25 | 50.17% | 17.38% |
| Potential Loyalist | 665 (30.3%) | 289.35 | 14.47% | 11.88% |
| At Risk | 458 (20.9%) | 61.88 | 2.13% | 4.37% |
| Lost | 68 (3.1%) | 32.47 | 0.17% | 0.00% |

![RFM segments](screenshots/04_rfm_segments.png)

Re-running without the 6 inconsistent records left Champion and Loyal unchanged (329 and 673). Because Monetary is one of the three RFM inputs, the revenue share of the top segments is partly built in; the **response gap between segments** is the less circular result. RFM and the final response are measured at the same point in time, so it is an association, not a prediction.

### Campaign performance

| Campaign | Accepted | Rate |
|---|---|---|
| Final | 328 | 14.96% |
| Campaign 4 | 165 | 7.52% |
| Campaign 5 | 161 | 7.34% |
| Campaign 3 | 159 | 7.25% |
| Campaign 1 | 142 | 6.48% |
| Campaign 2 | 29 | 1.32% |

Both campaigns cover the same customers, so Campaign 1 vs 2 uses McNemar's paired test: 129 accepted Campaign 1 only, 16 accepted Campaign 2 only, 13 both, 2,035 neither; chi-square 86.5, p < 0.001.

![Campaign analysis](screenshots/05_campaign_analysis.png)

### Customer value

- Customers who accepted at least one campaign (597) spend 1,002.67 on average vs 458.08 for those who never did (1,596), about 2.19x. There is no control group, so this does not show the campaigns caused the extra spend.
- 827 customers (37.7%) account for 80% of revenue.
- Spend by category: Wines 667,006, Meat 366,920, Gold 96,889, Fish 82,100, Sweets 59,294, Fruits 57,481.

### Channels and countries

- Purchase counts: Store 46.1%, Web 32.7%, Catalog 21.2%. Catalog share is higher in the best segments (Champion 27.3%, Loyal 23.8%, At Risk 8.4%, Lost 3.1%).
- Spain holds 48.0% of spend, in line with its 48.1% of customers; average spend is 532 to 635 in every country with a meaningful sample. India has the lowest final acceptance (8.84%). Mexico has 3 customers, so its figures are not meaningful.

![Channel mix](screenshots/05_channel_mix.png)

## Recommendations (hypotheses to test)

1. Prioritise retention for Champion and Loyal customers over broad discounting.
2. Review Campaign 2's targeting and offer before reusing it. **Size of the gap:** Campaign 1 reached 142 accepters and Campaign 2 only 29, so matching Campaign 1's 6.48% rate would have meant about **113 more accepters** (assuming the same customers were contacted, which the data does not confirm).
3. Use RFM segment as a targeting filter and test it against the current approach. **Size of the effect:** in the final campaign, Champion and Loyal customers were 45.7% of customers (1,002) but gave 229 of the 328 accepters (69.8%), an acceptance rate of 22.9% against 15.0% overall. Contacting only them would have kept about 7 in 10 accepters with less than half the contacts. This is measured on the same snapshot as the RFM scores, so it needs an A/B test before anyone relies on it.
4. Give At Risk customers a low-cost win-back offer only (4.37% acceptance, 2.13% of revenue).
5. Test catalog-based offers for Loyal customers.
6. Spain is the main market by volume, not because its customers are worth more. Review why India accepts less.

## Limitations

- **RFM revenue share is partly built in.** Monetary is one of the three RFM inputs, so top segments holding most of the revenue is expected by construction. The gap in campaign response between segments is the less circular result.
- **Recency looks uniformly generated.** It is spread evenly from 0 to 99 days and is unrelated to spend or purchase count, which real purchase data rarely is, so the field may be capped or partly synthetic. It still carries signal for the final campaign (26.4% acceptance at 24 days or less vs 7.0% at 75 days or more). Findings describe this dataset and may not transfer to a live customer base. Test details: [docs/analysis_notes.md](docs/analysis_notes.md#recency-distribution).
- **Missing income is not random** (see [Profiling and cleaning](#profiling-and-cleaning)), so any income analysis would need imputation by country, not one overall value.
- **Not done:** ROI, CAC or true conversion rate (no cost or targeting data); causal claims about campaigns, channels or segments; imputation of missing income; spend per channel (purchase counts only); basket or cross-sell analysis.

## More screenshots

| Step | Output |
|---|---|
| Profiling | ![Profiling](screenshots/01_profiling_summary.png) |
| Before and after | ![Before and after](screenshots/03_before_after_summary.png) |
| RFM sensitivity | ![RFM sensitivity](screenshots/04_rfm_sensitivity.png) |
| Customer value | ![Customer value](screenshots/05_customer_value.png) |
| Country view | ![Country view](screenshots/05_country_view.png) |

## Author

**Prasobh R** · [Portfolio](https://prasobh-r.github.io/portfolio-website/) · MIT licence (see [LICENSE](LICENSE)).

Skills demonstrated: data profiling and cleaning with audit trail, automated validation, RFM segmentation, campaign analysis (McNemar paired test), T-SQL star schema, Power BI with DAX and Deneb.
