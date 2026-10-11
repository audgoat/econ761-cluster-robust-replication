# Cluster-Robust Inference: Replication and Extensions

Term project for ECON 761 — Time Series Econometrics, McGill University (Fall 2026).

## 1. Project Overview

This project replicates and extends the empirical analysis in:

MacKinnon, J. G., Nielsen, M. Ø., & Webb, M. D. (2023). [*Cluster-robust inference: A guide to empirical practice*](https://doi.org/10.1016/j.jeconom.2022.04.001). Journal of Econometrics, 232(2), 272–299.

The paper examines alternative methods for conducting statistical inference with clustered data, including cluster-robust variance estimators, cluster-jackknife procedures, and wild-cluster-bootstrap methods.

Our project investigates whether newer inference methods alter the empirical conclusions of the original paper.

**Research question:**

*Do the conclusions of MacKinnon, Nielsen, and Webb's empirical application change when newer cluster-jackknife and bootstrap methods are used?*

## 2. Research Objectives

### 2.1 Replication

Our first objective is to reproduce the paper's key results, focusing on its empirical application examining the effects of minimum wages on teenage employment, hours worked, and school enrolment.

We aim to reproduce the reported estimates and compare the inference procedures considered in the original study.

### 2.2 Extension: Two-Way Cluster-Jackknife Inference

Our main proposed extension is to implement newer two-way cluster-jackknife methods developed in:

MacKinnon, J. G., Nielsen, M. Ø., & Webb, M. D. (2024). [*Jackknife inference with two-way clustering*](https://arxiv.org/abs/2406.08880).

We plan to apply these methods to the original minimum-wage specifications and compare the resulting standard errors, p-values, and statistical conclusions with conventional two-way cluster-robust and wild-cluster-bootstrap inference.

### 2.3 Additional Robustness: Binary-Response Models

A possible additional extension is to re-estimate the employment and school-enrolment specifications using binary-response models, particularly logit.

We would investigate recently developed cluster-jackknife and wild-bootstrap procedures for nonlinear models to assess whether the results are sensitive to model specification and inference method.

### 2.4 Practitioner Checklist

Drawing on the original paper, subsequent methodological developments, and our empirical findings, we aim to prepare a concise practitioner checklist covering diagnostics, clustering choices, and inference procedures.

The scope of the extensions remains tentative and will depend on replication results and implementation feasibility.

## 3. Original Replication Materials

The original replication package is available from the [authors' website](http://qed.econ.queensu.ca/pub/faculty/mackinnon/guide/).

It contains:

- `MNW-guide-replic-do-files.zip` — Stata replication code and supporting commands.
- `MNW-guide-datasets.zip` — Data for the minimum-wage application.
- `guide-readme.txt` — Original documentation.

The supplied replication scripts reproduce Tables 1 and 3, along with the test statistics and asymptotic p-values in Table 2.

The bootstrap p-values in Table 2 were originally computed using a separate Fortran program and cannot be directly reproduced in full using only the supplied Stata scripts.

The initial repository commit preserves the original Stata files, and is tagged `original-replication-package`.

## 4. Repository Structure

```text
econ761-cluster-robust-replication/
├── code/
│   ├── original/         # Authors' original Stata files (unchanged)
│   ├── replication/      # Our replication and verification scripts
│   └── extensions/       # Additional inference methods
├── data/                 # Original datasets (not tracked by Git)
├── output/
│   ├── tables/           # Final regression tables and results (tracked)
│   ├── figures/          # Final figures (tracked)
│   └── temp/             # Temporary outputs (not tracked)
├── guide-readme.txt      # Authors' original documentation
├── .gitignore
└── README.md
```

### Code organization

- **`code/original/`** contains the authors' original Stata scripts and supporting files. These files are preserved unchanged.
- **`code/replication/`** contains our scripts for reproducing, verifying, and documenting the published results.
- **`code/extensions/`** contains implementations of additional inference procedures, including the proposed two-way cluster-jackknife methods.

### Data and outputs

The original datasets are excluded from Git and must be downloaded separately from the authors' website.

Final tables, figures, and small result files are tracked on GitHub so that both collaborators can inspect the latest results without rerunning every estimation procedure.

Temporary outputs, intermediate datasets, and Stata log files are excluded from version control.

## 5. Getting Started

### Clone the repository

```bash
git clone https://github.com/OWNER/econ761-cluster-robust-replication.git
cd econ761-cluster-robust-replication
```

Replace `OWNER` with the repository owner's GitHub username. Collaborators must have access to the private repository.

### Download the data

Download `MNW-guide-datasets.zip` from the authors' replication page and extract the following files into `data/`:

- `min_wage_teen_empop.csv`
- `min_wage_teen_hours2.csv`

Datasets are excluded from Git version control and must be downloaded separately by each collaborator.

### Software

The original replication code uses Stata.

Required packages, software versions, and execution instructions will be documented as the original scripts are tested.

## 6. Collaboration Workflow

Both collaborators work from the same GitHub repository.

- Pull the latest `main` branch before beginning a new task.
- Create short-lived branches for replication tasks and extensions.
- Use descriptive commit messages.
- Merge changes through pull requests.
- Keep original code recoverable and document any modifications.
- Do not commit original datasets, temporary files, or machine-specific configurations.

The `main` branch contains the latest integrated version of the project.

## 7. Replication Notes

We will document any discrepancies between reproduced and published results, differences across software versions, changes to the original code, and implementation decisions affecting inference.