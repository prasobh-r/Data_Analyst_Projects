# Kerala Essential Commodities: Price-Risk MIS

![Excel](https://img.shields.io/badge/Excel-MIS_Dashboard-217346?logo=microsoftexcel&logoColor=white)
![Python](https://img.shields.io/badge/Python-Validation_and_Backtest-3776AB?logo=python&logoColor=white)

> A monthly price-pressure monitoring pack built from **700K+ daily retail prices** (14 Kerala districts, 72 essential commodities, January 2023 to February 2026): a 0 to 100 risk score, an exception report and a one-page Excel dashboard. In February 2026 it flags **dry chillies** as the only Red alert (price +15.0% month on month, +41.9% year on year, in all 14 districts).

![Dashboard](docs/screenshots/dashboard.png)

## TL;DR for a busy reader

| Question | Answer |
|---|---|
| What does it do? | Scores 60 commodities each month on seven price-based signals, ranks them, and lists Red / Amber alerts with the price direction and a suggested action. |
| What does it show now? | Feb 2026: **dry chillies is the only Red alert** (score about 75). Garlic and Ladies Finger are Amber; garlic is *easing* (-3.9% month on month) from a high level. |
| Can the numbers be trusted? | The scoring was built twice, in Excel formulas and in pandas, and **all 1,560 scored commodity-months match**. About 120,000 formulas recalculate with zero errors. |
| Does a high score predict a price rise? | **Only weakly, and the project says so.** Red and Amber flags are followed by a 5%+ rise about twice as often as average (29.1% and 33.0% vs a 14.7% base rate), but most of that comes from some commodities simply being volatile. Three months after a Red flag the price is usually lower (71% of cases). Read it as "a spike is in progress", not "a surge is coming". |
| Where does the data come from? | Department of Economics and Statistics, Government of Kerala. The cleaning, scoring and workbook are independent work, not official statistics. |

**Stack:** Advanced Excel (formula-driven scoring, drop-down dashboard) · Python (pandas: independent validation and backtest) · SQL on Google BigQuery (star schema, window functions)

**Contents:** [Business question](#business-question) · [Key findings](#key-findings) · [Using the workbook](#using-the-workbook) · [Data source and attribution](#data-source-and-attribution) · [Method](#method-in-brief) · [Validation](#validation) · [Backtest](#backtest) · [BigQuery SQL rebuild](#bigquery-sql-rebuild) · [Reproduce](#reproduce) · [Limitations](#limitations) · [Repository layout](#repository-layout)

## Business question

Which essential commodities and districts show the strongest signs of price pressure, and where should analysts focus attention to catch potential price spikes and supply-related stress early?

The risk score is a **price-only indicator of current price pressure**. It is not a shortage forecast, and the [backtest](#backtest) shows it should not be read as a predictor of further rises.

## Key findings

Data through 27 February 2026.

- **Feb 2026:** dry chillies is the only Red alert (score about 75): price **+15.0% month on month** and **+41.9% year on year**, and all 14 districts are more than 10% above their own 12-month averages, a statewide pattern. Garlic and Ladies Finger are Amber; garlic is *easing* (-3.9% month on month) from a high level, which is why the Top 10 shows direction. 60 of 72 commodities are scored; 12 are excluded for thin district coverage.
- **Coconut oil (Kera)** rose from about Rs 165/L (Jan 2023) to a peak of about Rs 466 (Oct 2025) and was Red in Jan 2025 and Jun to Aug 2025, before easing to about Rs 380. Its volatility stayed low because the rise was steady, which is why year-on-year change and deviation from the 12-month average are scored separately from volatility.
- **Most repeatedly flagged (Red months, Jan 2024 to Feb 2026):** garlic 8, coconut sold per 10 nos 6, onion big 6, tomato 5.
- Red commodities per month ranged from 0 to 10, peaking in May and Jun 2024; there were no Red alerts from Feb to May 2025.

![Group heatmap](docs/screenshots/group_heatmap.png)

## Using the workbook

1. Open `Kerala_Commodity_Price_Risk_MIS.xlsx` and go to the **Dashboard** sheet.
2. Pick a reporting month in the yellow cell (C4) and a commodity for the trend charts (G4).
3. Read the KPI cards and the Top 10 alerts. Each alert shows the **price direction** (Rising / Flat / Easing, month on month) next to its risk score, because a high score can be a price that is already falling back. Open **Watchlist** for the full exception report with suggested actions.
4. Use **Group_Heatmap** and **District_View** for trends and district comparisons; change scoring settings on **Assumptions**.

## Data source and attribution

**Official sources (Department of Economics and Statistics, Government of Kerala):**

1. [Essential Commodity Price Dataset (dataset 67)](https://ecostat.kerala.gov.in/dataset/67)
2. [State Dashboard: Prices of Essential Commodities](https://ecostat.kerala.gov.in/state-dashboard-prices-of-essential-commodities?lang=mal) (Malayalam version of the page)

The dashboard describes daily retail prices of essential food commodities collected at the 14 district headquarters on working days. When data is unavailable for a day, the dashboard is described as showing the last available day's data. *The data runs to 27 Feb 2026; the exact download date was not recorded.*

**Coverage:** 3 Jan 2023 to 27 Feb 2026 | 14 districts | 70 commodities in 2023 and 72 from 2024 | 874 reporting dates (working-day reporting, so a calendar date without records is not automatically missing data).

**Data preparation:** the yearly source files (2023 to 2026) were cleaned into `data/fact_daily_prices_clean.csv` with commodity, district and date dimensions; checks for missing, duplicate and non-positive prices; coverage checks; daily-to-monthly aggregation.

**Attribution:** source data belongs to the Department of Economics and Statistics, Government of Kerala. The cleaning, risk scoring, workbook and documentation in this repository are independent work; they are not official statistics and are not endorsed by the Department.

| Source file | Records | Districts | Commodities | Missing prices | Low-coverage days |
|---|---:|---:|---:|---:|---:|
| 2023 | 220,899 | 14 | 70 | 0 | 0 |
| 2024 | 220,689 | 14 | 72 | 0 | 5 |
| 2025 | 225,092 | 14 | 72 | 0 | 2 |
| 2026 (to 27 Feb) | 35,268 | 14 | 72 | 0 | 2 |
| **Total** | **701,948** | | | **0** | **9** |

"Low-coverage days" are flagged in the source quality report (`data/data_quality_report.csv`); the file does not document the threshold. Zero duplicate (date, district, commodity) rows and zero non-positive prices were found. All 14 districts appear in every year, but coverage varies by commodity (some are reported by only 1 to 3 districts). Full log: [docs/DATA_QUALITY_LOG.md](docs/DATA_QUALITY_LOG.md).

## Method in brief

A **0 to 100 risk score** is the weighted average of seven component scores, each `MIN(1, value / cap) x 100`, measuring **upward** price pressure: price momentum (20%), volatility (15%), deviation from the 12-month average (20%), year-on-year change (15%), district dispersion (10%), breadth of rise across districts (10%) and seasonal pressure (10%). **Red** is 65 or above, **Amber** 40 or above, otherwise **Green**. Commodities reported by fewer than 5 districts are excluded from ranking, not scored zero. Weights, caps and thresholds are inputs on the `Assumptions` sheet.

District dispersion and breadth of rise are price-based proxies for supply stress; they do not measure shortages directly. Full detail: [docs/METHODOLOGY.md](docs/METHODOLOGY.md). Sheet-by-sheet guide: [docs/WORKBOOK_GUIDE.md](docs/WORKBOOK_GUIDE.md).

## Validation

Checked:

- **Risk scores:** the scoring was implemented independently in Excel formulas and in pandas. All 1,560 scored commodity-months match (maximum score difference about 2e-13; no class, risk-type or spread-signal mismatches).
- **Reporting sheets:** 112 District_View cells, 96 Group_Heatmap cells and the Watchlist Top 15 order for Feb 2026 match the pandas results; switching month and commodity (Aug 2025) reproduced the expected rankings.
- **Recalculation:** about 120,000 formulas recalculated in LibreOffice with zero errors.
- **Monthly aggregation:** recomputed monthly averages vs `archive/monthly_price_changes.csv`: median difference 0.02%, 95th percentile 0.23%, maximum 4.7% (a commodity reported by two districts).

Backtested (next section): whether high scores precede later price rises. Not done: a backtest of the supplied forecasts (the files hold only future predictions).

## Backtest

Question: do Red and Amber flags precede price rises? Tested on 1,500 scored commodity-months (Jan 2024 to Jan 2026), with intervals from a bootstrap over commodities. Full write-up: [docs/BACKTEST.md](docs/BACKTEST.md).

| Alert class | Months | Price up 5%+ next month | Median change after 3 months |
|---|---:|---:|---:|
| Red | 86 | 29.1% (95% interval 20 to 38%) | -12.9% |
| Amber | 209 | 33.0% (26 to 39%) | -3.4% |
| Green | 1,205 | 10.5% (8 to 14%) | +0.2% |

Base rate: 14.7%. What the test shows, and what it does not:

- Red and Amber flags are followed by a 5%+ rise about twice as often as average, and the pattern holds across event sizes, two sub-periods, without the seasonal component and without the most frequently Red commodities.
- **Most of this comes from some commodities being volatile.** A rule using only a commodity's own past frequency of 5% rises does as well (AUC 0.758 vs 0.762), and within a single commodity the score times rises poorly (AUC 0.53). Ranking commodities each month shows no reliable skill (rank correlation 0.03).
- **Three months after a Red flag the price is usually lower** (71% of cases), so Red marks a spike in progress, not a coming surge.
- **In-sample:** weights and caps were calibrated on the same data, so this is a consistency check, not an out-of-sample test. The supplied forecasts are not backtested.

![Backtest](docs/screenshots/backtest.png)

## BigQuery SQL rebuild

An extension that rebuilds the monthly aggregation and two of the score inputs in **Google BigQuery** (free sandbox), to show the same logic running in SQL on a cloud data warehouse. The four star-schema tables in `data/` (1 fact + 3 dimensions, 701,948 daily rows) were loaded as they are. The Excel workbook and the pandas pipeline remain the main deliverable.

| File | What it does |
|---|---|
| [`sql/01_profile_and_validate.sql`](sql/01_profile_and_validate.sql) | Row counts by year; missing and non-positive prices; duplicate (date, district, commodity) keys |
| [`sql/02_district_month_and_monthly_item.sql`](sql/02_district_month_and_monthly_item.sql) | District-month means (a district-month needs 5 or more daily observations), then state average, number of districts and district dispersion (CV) per commodity-month |
| [`sql/03_item_signals.sql`](sql/03_item_signals.sql) | Month-on-month change and deviation from the prior 12-month average, using window functions (`LAG`, `ROWS BETWEEN 12 PRECEDING AND 1 PRECEDING`) |
| [`sql/04_verify.sql`](sql/04_verify.sql) | Row and null counts of the signals table; Tomato spot-check against the workbook |

**Checks**

- Row counts by year in BigQuery match the source table above (2023: 220,899; 2024: 220,689; 2025: 225,092; 2026: 35,268; total 701,948), with 0 missing prices, 0 non-positive prices and 0 duplicate (date, district, commodity) keys.
- `item_signals` has 2,694 rows (one per commodity-month with data). `dev_vs_12m` is empty for 576 rows: the first 8 months of each of the 72 commodities, which do not yet have the 8 prior months the rule requires.
- Spot-check of the Tomato state average (Rs per the item's unit) against `Data_Calc` in the workbook:

| Month | BigQuery | Excel workbook |
|---|---:|---:|
| Feb 2026 | 34.0000 | 34.0000 |
| Jan 2026 | 47.0463 | 47.0463 |
| Dec 2025 | 61.4124 | 61.4124 |

![Row counts by year](docs/screenshots/01a_row_counts_by_year.png)

![Data quality checks](docs/screenshots/01b_data_quality_checks.png)

![item_signals row check](docs/screenshots/04_item_signals_row_check.png)

![Tomato spot-check](docs/screenshots/05_tomato_state_avg_check.png)

**Scope:** the SQL covers the monthly aggregation, month-on-month change and 12-month deviation only. The full seven-indicator score, breadth of rise, seasonal index and backtest stay in Excel and pandas. The check above is a spot-check of one commodity, not a full reconciliation.

**To reproduce in BigQuery:** create a dataset named `kerala_prices`, upload the four CSVs from `data/` (`fact_daily_prices_clean`, `dim_date`, `dim_item`, `dim_district`) as tables with the same names (auto-detect schema, skip 1 header row), then run the SQL files in order. The sandbox has no billing, so tables expire after 60 days and the queries are run manually (no scheduled queries). More screenshots are in `docs/screenshots/`.

## Reproduce

**Option A: Jupyter notebook (step by step)**

```bash
pip install -r requirements.txt
jupyter lab          # open notebooks/Kerala_Commodity_Risk_Pipeline.ipynb, then Run > Run All Cells
```

**Option B: scripts**

```bash
python scripts/01_prepare_monthly.py      # must run first: writes build/*.pkl
python scripts/02_validate_monthly.py     # optional cross-check
python scripts/03_build_workbook.py       # writes build/Kerala_Commodity_Price_Risk_MIS_rebuilt.xlsx
python scripts/04_backtest_risk_score.py  # writes backtest/*.csv and docs/screenshots/backtest.png (about 30 s)
```

On Windows PowerShell, create and activate a virtual environment first: `python -m venv .venv` then `.\.venv\Scripts\Activate.ps1`. Rebuilt workbooks are written to `build/` so the committed workbook is never overwritten (set `MIS_OUT` to choose another path). A script-built workbook has no cached values and is set to calculate when opened in Excel; recalculate with LibreOffice before previewing it elsewhere. Tested with Python 3.12, pandas 3.0.2, numpy 2.4.4, openpyxl 3.1.5.

## Limitations

The four that matter most for reading the results. All nine are listed in [docs/LIMITATIONS.md](docs/LIMITATIONS.md).

1. **Price data only.** No market arrivals, stock, rainfall or import data, so supply stress is inferred from price-based proxies.
2. **The risk score is not a proven predictor.** The backtest is in-sample (weights, caps and thresholds are analyst-defined and were calibrated on the same period) and shows little ability to time rises within a commodity or to rank commodities month by month. Test sensitivity before operational use.
3. **Possible carried-forward prices.** 89.0% of daily prices equal the previous record for the same district and commodity (no single date exceeds 94.5%, so there are no whole-day copies). Retail prices are sticky, but if the source repeats the last available day, some values may be stale; this cannot be separated from genuinely unchanged prices. Monthly means dampen the effect.
4. **Uneven coverage.** Some commodities are reported by few districts; 12 of 72 are excluded in Feb 2026. Commodity coverage also changes slightly between years (70 to 72).

**Next steps:** test the score on data after Feb 2026, backtest the forecasts (refit at past cut-offs), add arrivals and rainfall data, add district-level risk scores, and build the Power Pivot model with DAX and slicers.

## Repository layout

```
.
├── Kerala_Commodity_Price_Risk_MIS.xlsx   # main deliverable (already recalculated)
├── data/                                  # 9 input files used by the workbook
├── backtest/                              # backtest outputs (CSV)
├── sql/                                   # BigQuery rebuild of the monthly aggregation and signals
│   ├── 01_profile_and_validate.sql
│   ├── 02_district_month_and_monthly_item.sql
│   ├── 03_item_signals.sql
│   └── 04_verify.sql
├── archive/                               # earlier outputs kept for transparency (superseded or cross-check; not inputs)
├── notebooks/
│   └── Kerala_Commodity_Risk_Pipeline.ipynb
├── scripts/
│   ├── monthly_aggregation.py             # shared daily -> monthly logic
│   ├── 01_prepare_monthly.py
│   ├── 02_validate_monthly.py
│   ├── 03_build_workbook.py
│   ├── 04_backtest_risk_score.py          # does a high score precede a price rise?
│   └── risk_score.py                      # pandas replica of the scoring logic
├── docs/
│   ├── METHODOLOGY.md
│   ├── WORKBOOK_GUIDE.md
│   ├── DATA_DICTIONARY.md
│   ├── DATA_QUALITY_LOG.md
│   ├── BACKTEST.md
│   ├── LIMITATIONS.md                     # all nine limitations
│   ├── Dataset_Usage.xlsx
│   └── screenshots/
├── build/                                 # generated files (git-ignored)
├── requirements.txt
└── .gitignore
```

## Author and licence

**Prasobh R** · [LinkedIn](https://www.linkedin.com/in/prasobh04) · [Portfolio](https://prasobh-r.github.io/portfolio-website/)

Skills demonstrated: formula-driven Excel modelling and dashboards, composite risk scoring, independent validation in pandas, backtesting with bootstrap intervals, data cleaning and quality checks on 700K+ records, SQL on Google BigQuery (star schema, window functions).

Code licence: MIT (see `LICENSE`; it covers the code only). Source data remains subject to the terms of the Department of Economics and Statistics, Government of Kerala; confirm them before redistributing the data files.
