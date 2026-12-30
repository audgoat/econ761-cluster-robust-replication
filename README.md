# Cluster-Robust Inference: Replication and Extensions

Replication package for Audrey Ruel-Gauthier and Maria Sedhom,
McGill University (2026).

## Paper and presentation

- [Paper (PDF)](output/paper/cluster_robust_replication.pdf)
- [Presentation (PDF)](output/presentation/cluster_robust_replication_slides.pdf)

This repository replicates and extends the empirical application of
MacKinnon, Nielsen, and Webb (2023),
[*Cluster-robust inference: A guide to empirical practice*](https://doi.org/10.1016/j.jeconom.2022.04.001),
published in the Journal of Econometrics. The two extensions are:
1. **Two-way cluster-jackknife inference:** conventional CV1(3), jackknife CV3(3), and CV3(max) analytical inference alongside the wild cluster restricted (WCR) bootstrap, clustering by state and year or region and year.
2. **Logit models:** LPM coefficients and logit average marginal effects on matched samples, followed by logit CV1, CV3L, CV3, WCLR-C, and WCLR-S inference, clustering separately by state or region.

## Repository structure

```text
econ761-cluster-robust-replication/
├── code/
│   ├── 00_master.do          # Paths, controls, RNG, and bootstrap defaults
│   ├── original/             # Authors' replication package
│   ├── replication/          # Scripts for Tables 1–3
│   └── extensions/           # Scripts for Tables 4–5
├── data/                     # Downloaded CSV inputs; excluded from Git
├── output/
│   ├── tables/               # Generated LaTeX fragments and Excel workbooks
│   ├── paper/                # Manuscript, references.bib, and compiled PDF
│   ├── presentation/         # Slides and table-reading/formatting helpers
│   ├── logs/                 # Stata logs; excluded from Git
│   └── temp/                 # Local temporary files; excluded from Git
├── guide-readme.txt          # Documentation accompanying the original materials
└── README.md
```


## Data

The prepared inputs come from the original authors' minimum-wage replication package, using American Community Survey data for teenagers aged 16–19 in 2005–2019. Download `MNW-guide-datasets.zip` from the [authors' replication page](https://qed.econ.queensu.ca/pub/faculty/mackinnon/guide/), create `data/`, and extract these files directly into it:

| Required path | Contents |
| --- | --- |
| `data/min_wage_teen_hours2.csv` | Hours worked among employed teenagers |
| `data/min_wage_teen_empop.csv` | Employment and student-status outcomes |

The CSV files are excluded from version control. Ensure they are available locally, rather than only as cloud-storage placeholders. The scripts do not download data or reconstruct the inputs from raw ACS files. The authors' code archive, `MNW-guide-replic-do-files.zip`, is available on the same page. Their original scripts are available in `code/original/`.

## Software

- **Stata 16 or later:** the master and extension scripts specify `version 16.0`. 
- **Stata packages:** `boottest` (including its `waldtest` wrapper) and `logitjack`. Install from Stata:

  ```stata
  net install boottest, replace from(https://raw.githubusercontent.com/droodman/boottest/v4.4.13)
  ssc install logitjack, replace
  which boottest
  which waldtest
  which logitjack
  ```

The analysis uses `boottest` (version 4.4.13) and `logitjack`.
The modified `summclust.ado` and `MNWTEST.do` routines are
included in `code/original/`. Use the bundled routines rather
than replacing them with other versions.
- **LaTeX (optional):** A standard TeX distribution with `latexmk`
  is required to compile the manuscript.

## Reproduce the tables

1. Clone or download this repository:

   ```sh
   git clone https://github.com/audgoat/econ761-cluster-robust-replication.git
   ```

2. Download the required datasets and install the Stata packages
   described above.

3. In Stata, change the working directory to the repository root and run:

   ```stata
   cd "/path/to/econ761-cluster-robust-replication"
   do "code/00_master.do"
   ```

   The master uses the current directory as the project root; no path edits
   in the scripts are needed. It stops if `code/00_master.do` is not found
   under that directory. Select individual analyses by commenting out their
   script calls in the master.

4. Generated tables are saved in `output/tables/` in LaTeX
   and Excel formats. Stata logs are saved in `output/logs/`.

### Computational considerations

The master script uses the `mt64` random-number generator with
seed `98789`. The default number of bootstrap replications is
99,999. Table 2 retains the existing two-draw computational check;
the master restores 99,999 replications immediately afterward.

Bootstrap calculations and the logit extension can be
computationally intensive. Rerunning the scripts overwrites
the existing table outputs.

## Script–table correspondence

Script paths below are relative to `code/`. Each output stem denotes `.tex` and `.xlsx` files in `output/tables/`, plus a corresponding `.log` in `output/logs/`.

| Paper table | Script | Output stem |
| --- | --- | --- |
| 1: Minimum-wage estimates and inference | `replication/01_table_1.do` | `table_1` |
| 2: Score-variance tests for clustering | `replication/02_table_2.do` | `table_2` |
| 3: Cluster heterogeneity diagnostics | `replication/03_table_3.do` | `table_3` |
| 4: Two-way cluster-jackknife inference (Extension 1) | `extensions/01_extension_table_1.do` | `extension_table_1` |
| 5: LPM/logit effects and inference (Extension 2) | `extensions/02_extension_table_2.do` | `extension_table_2` |


