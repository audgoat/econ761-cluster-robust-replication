/*******************************************************************************
01_extension_table_1.do

Purpose:
    Extension Table 1 compares conventional two-way CV1 inference, the
    original wild cluster restricted (WCR) bootstrap, and the two-way CV3max
    cluster-jackknife method for the minimum-wage application.

The extension numbering is independent of the replication numbering:
    code/replication/01_table_1.do
    code/extensions/01_extension_table_1.do

Run this file through code/00_master.do.

Outputs:
    output/tables/extension_table_1.xlsx
    output/tables/extension_table_1.tex
    output/logs/extension_table_1.log

The table contains:
    Panel A: two-way clustering by state and year
    Panel B: two-way clustering by region and year

CV1 uses the conventional inclusion-exclusion variance V_G + V_H - V_I.
CV3max is the two-way cluster-jackknife procedure implemented by the current
repository version of summclust. Inference uses min(G,H)-1 degrees of freedom.
*******************************************************************************/

version 16.0
set more off

if "$ORIGINAL" == "" | "$TABLES" == "" | "$LOGS" == "" | ///
    "$CSV_HOURS" == "" | "$CSV_EMPOP" == "" | ///
    "$REP_XVARS" == "" | "$REP_FEVARS" == "" {
    display as error "Run code/00_master.do first to define the project globals."
    exit 198
}

capture log close extension_table_1
log using "$LOGS/extension_table_1.log", ///
    name(extension_table_1) text replace

* Use the repository copy so the extension is not affected by another
* summclust version installed elsewhere on the computer.
capture program drop summclust
quietly run "$ORIGINAL/summclust.ado"

capture which boottest
if _rc {
    display as error "boottest is required. This project was tested with version 4.4.13."
    display as error "Install it with: net install boottest, replace from(https://raw.githubusercontent.com/droodman/boottest/v4.4.13)"
    log close extension_table_1
    exit 199
}

local boot_reps $REP_B
if "$EXT_B" != "" local boot_reps $EXT_B

if missing(`boot_reps') | `boot_reps' <= 0 {
    display as error "Define REP_B or EXT_B as a positive number of bootstrap replications."
    log close extension_table_1
    exit 198
}

set seed $REP_SEED

* Rows 1-3: state and year. Rows 4-6: region and year.
* Columns: beta, conventional CV1 SE/P, WCR P, CV3max SE/P.
matrix EXTENSION_TABLE_1 = J(6, 6, .)
matrix rownames EXTENSION_TABLE_1 = ///
    StateYear_Hours StateYear_Employed StateYear_Student ///
    RegionYear_Hours RegionYear_Employed RegionYear_Student
matrix colnames EXTENSION_TABLE_1 = ///
    beta CV1_se CV1_p WCR_p CV3max_se CV3max_p

local outcome_number = 0

foreach outcome in hours2 empop student {
    local outcome_number = `outcome_number' + 1

    if "`outcome'" == "hours2" {
        insheet using "$CSV_HOURS", clear
    }
    else {
        insheet using "$CSV_EMPOP", clear
    }

    foreach design in state_year region_year {
        if "`design'" == "state_year" {
            local row = `outcome_number'
            local clusters statefip year
            local boot_cluster year
            local boot_weight rademacher
        }
        else {
            local row = `outcome_number' + 3
            local clusters region year
            local boot_cluster region
            local boot_weight webb
        }

        * New two-way CV3max cluster-jackknife results and the corresponding
        * conventional two-way CV1 variance from the same fitted model.
        quietly summclust `outcome' mw $REP_XVARS, ///
            fevar($REP_FEVARS) cluster(`clusters') nograph

        tempname b_extension
        matrix `b_extension' = r(b)

        local beta = `b_extension'[1,1]
        local degrees_freedom = r(df_r)
        local cv1_se = r(cv1_conventional_se)
        local cv3max_se = r(cv3_max_se)

        local cv1_p = .
        if `cv1_se' < . & `cv1_se' > 0 {
            local cv1_p = 2 * ttail(`degrees_freedom', ///
                abs(`beta' / `cv1_se'))
        }

        local cv3max_p = .
        if `cv3max_se' < . & `cv3max_se' > 0 {
            local cv3max_p = 2 * ttail(`degrees_freedom', ///
                abs(`beta' / `cv3max_se'))
        }

        * Refit the original regression before running boottest.
        quietly regress `outcome' mw $REP_CONTROLS, vce(robust)

        boottest mw = 0, cluster(`clusters') ///
            bootcluster(`boot_cluster') weight(`boot_weight') ///
            reps(`boot_reps') noci
        local wcr_p = r(p)

        matrix EXTENSION_TABLE_1[`row',1] = `beta'
        matrix EXTENSION_TABLE_1[`row',2] = `cv1_se'
        matrix EXTENSION_TABLE_1[`row',3] = `cv1_p'
        matrix EXTENSION_TABLE_1[`row',4] = `wcr_p'
        matrix EXTENSION_TABLE_1[`row',5] = `cv3max_se'
        matrix EXTENSION_TABLE_1[`row',6] = `cv3max_p'
    }
}

matrix list EXTENSION_TABLE_1, format(%10.4f)

* -----------------------------------------------------------------------------
* Excel export
* -----------------------------------------------------------------------------

putexcel set "$TABLES/extension_table_1.xlsx", replace
putexcel A1 = ("Extension Table 1. Two-way cluster-jackknife inference")
putexcel A3 = ("Clustering") B3 = ("Outcome") C3 = ("Beta") ///
    D3 = ("CV1 SE") E3 = ("CV1 P value") F3 = ("WCR P value") ///
    G3 = ("CV3max SE") H3 = ("CV3max P value")
putexcel A3:H3, bold

local clustering_1 "State and year"
local clustering_2 "State and year"
local clustering_3 "State and year"
local clustering_4 "Region and year"
local clustering_5 "Region and year"
local clustering_6 "Region and year"

local outcome_1 "Hours"
local outcome_2 "Employed"
local outcome_3 "Student"
local outcome_4 "Hours"
local outcome_5 "Employed"
local outcome_6 "Student"

forvalues row = 1/6 {
    local excel_row = `row' + 3
    putexcel A`excel_row' = ("`clustering_`row''") ///
        B`excel_row' = ("`outcome_`row''")
}

putexcel C4 = matrix(EXTENSION_TABLE_1), nformat("0.0000")
putexcel A11 = ("Notes:")
putexcel A12 = ("CV1 is the conventional two-way inclusion-exclusion estimator.")
putexcel A13 = ("CV3max is the two-way cluster-jackknife estimator.")
putexcel A14 = ("WCR bootstrap replications:") B14 = (`boot_reps')
putexcel A15 = ("Inference degrees of freedom equal min(G,H)-1.")

* Basic workbook styling is applied here so rerunning this do-file preserves
* a readable standalone Excel table. Column widths can still be adjusted in
* Excel without affecting the results.
putexcel A1:H15, font(Arial, 10)
putexcel A1:H1, merge bold font(Arial, 14) vcenter
putexcel A3:H3, bold hcenter vcenter fpattern(solid, green) ///
    font(Arial, 10, white) border(all, thin, black)
putexcel A4:H9, border(bottom, thin, gray)
putexcel A11, bold
putexcel A12:H15, font(Arial, 10, gray)

* -----------------------------------------------------------------------------
* LaTeX export: tabular fragment for the paper and presentation
* -----------------------------------------------------------------------------

capture file close extensiontable1tex
file open extensiontable1tex using ///
    "$TABLES/extension_table_1.tex", write replace text

file write extensiontable1tex ///
    "% Generated by code/extensions/01_extension_table_1.do." _n
file write extensiontable1tex ///
    "% WCR bootstrap replications: `boot_reps'." _n
file write extensiontable1tex ///
    "\begin{tabular}{@{}llrrrrrr@{}}" _n
file write extensiontable1tex "\toprule" _n
file write extensiontable1tex ///
    "Clustering & Outcome & \(\widehat{\beta}\) & CV\(_1\) SE & CV\(_1\) \(P\) & WCR \(P\) & CV\(_3^{\max}\) SE & CV\(_3^{\max}\) \(P\) " ///
    (char(92) + char(92)) _n
file write extensiontable1tex "\midrule" _n

forvalues row = 1/6 {
    if `row' == 4 {
        file write extensiontable1tex "\addlinespace[0.35em]" _n
    }

    file write extensiontable1tex ///
        "`clustering_`row'' & `outcome_`row'' & " ///
        %9.4f (EXTENSION_TABLE_1[`row',1]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',2]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',3]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',4]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',5]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',6]) " " ///
        (char(92) + char(92)) _n
}

file write extensiontable1tex "\bottomrule" _n
file write extensiontable1tex "\end{tabular}" _n
file close extensiontable1tex

display as result "Extension Table 1 completed."
display as text "Excel: $TABLES/extension_table_1.xlsx"
display as text "LaTeX: $TABLES/extension_table_1.tex"
display as text "Log: $LOGS/extension_table_1.log"

log close extension_table_1
