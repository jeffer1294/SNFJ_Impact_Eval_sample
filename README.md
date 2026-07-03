# Does Closing the Information Gap Improve Access to Justice? Evidence from Costa Rica's National Service of Judicial Facilitators (SNFJ)

**Author:** Jefferson Rodriguez-Najera · MPP, University of Virginia
**Method:** Two-way fixed-effects difference-in-differences and event studies · **Software:** Stata

---

## Overview

The National Service of Judicial Facilitators (*Servicio Nacional de Facilitadores Judiciales*, SNFJ) is a citizen-participation program that trains community members to provide legal orientation, mediation, and outreach to improve access to justice on behalf of the Costa Rican Judiciary. It was rolled out across cantons in staggered cohorts between 2013 and 2022. This repository evaluates whether the program changed the workload of local contravention courts - new cases filed (*entrados*) and cases resolved (*terminados*) - and whether effects spilled over into related legal areas (family, domestic violence, and child support).

> **Scope of this repository.** This is a work-in-progress portfolio sample. The analysis scripts focus on the **event study** and the **basic two-way fixed-effects (TWFE) DiD**. Modern staggered-adoption estimators (Callaway & Sant'Anna) and additional robustness tests are part of the ongoing paper and are still under review, so they are not included here.

## Research questions

- **H1 — Access to justice:** Did the SNFJ change the number of cases *new cases* in contraventional courts?
- **H2 — Resolution:** Did it change the number of *closed cases*?
- **H3 — Spillovers:** Do effects appear in adjacent areas (family, domestic violence, child support)?

## Data provided in this repository

This repository ships **cleaned, analysis-ready datasets** so the analysis scripts can be run directly. In [`data/`](data/):

| Dataset | Runs | Description |
|---------|------|-------------|
| `master_v3.dta` | script 6 | Canton–year panel for the contravention-court DiD |
| `familia.dta`   | script 8 | Family-court panel (spillovers) |
| `pensiones.dta` | script 8 | Child-support (*pensiones alimentarias*) panel (spillovers) |
| `violencia.dta` | script 8 | Domestic-violence panel (spillovers) |

**These datasets let you run scripts 6 and 8 directly.** Scripts 1–5 and 7 are the data-construction pipeline and are included **for reference only**: reproducing them requires the raw judicial-statistics and SNFJ source files, which are **not provided** here. The individual-level facilitator records (which contain personal attributes) are also not distributed.

- **Sources:** judicial caseload statistics published by the Costa Rican Judiciary (Poder Judicial), and SNFJ administrative records obtained through a public-information request.
- **Unit of analysis:** canton–year. **Treatment:** adoption of the SNFJ, timed by the canton's first-implementation year (`begin_year`).

## Methodology

- **TWFE DiD** — national (court + year FE) and within-circuit (court + circuit×year FE) specifications, with standard errors clustered at the court level.
- **Event studies** — dynamic relative-time coefficients (baseline *k* = −1) to inspect pre-trends and the timing of any effect, for both the national and within-circuit specifications.

## How to run

The project uses a main do-file and a single source of truth for paths:

1. Open `scripts/_SetDir.do` and set `global root` to your local copy of the repository.
2. Install the required Stata packages once:
   ```stata
   ssc install reghdfe
   ssc install ftools
   ssc install coefplot
   ssc install estout
   ```
3. Run `scripts/0. main.do`. It loads the directory globals from `_SetDir.do` and runs the analysis scripts (6 and 8) on the provided datasets. The data-construction scripts are listed but commented out, since they require the raw data.

Each script can also be run on its own: if the directory globals are not set, it sources `_SetDir.do` automatically.

## Repository structure

```
├── scripts/     0. main.do, _SetDir.do, and the numbered pipeline/analysis .do files
├── data/        Cleaned analysis panels (master_v3, familia, pensiones, violencia)
├── figures/     Event-study and trend plots (.png)
├── logs/        Stata logs are written here
└── README.md
```

## Key findings (baseline TWFE)

Estimated effects on the contravention caseload are **small and not statistically distinguishable from zero** in both the national and within-circuit TWFE specifications, and the event studies are consistent with parallel pre-trends. These are honest, precisely estimated near-null effects on the direct outcome with this specification; the value of the repository is a transparent, reproducible pipeline and a careful baseline design.

Other specifications using csid and robustness tests are showing other interesting results; however, as they are not finalized yet they are not shown in this repository.

## Selected figures

| | |
|---|---|
| ![Trends – new cases](figures/trend_ln_entrados.png) | ![Event study – new cases, national](figures/es_nat_ln_entrados.png) |
| Raw trends, treated vs. never-treated | Event study, new cases, national TWFE |

---

*This repository accompanies an independent-study research paper and is shared as a portfolio sample of applied data-work and causal inference in Stata.*
