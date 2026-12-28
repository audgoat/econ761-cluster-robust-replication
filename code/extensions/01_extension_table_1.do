/*******************************************************************************
01_extension_table_1.do

Purpose:
    Extension Table 1 compares conventional two-way CV1 inference, the
    original wild cluster restricted (WCR) bootstrap, the two-way CV3max
    cluster jackknife, and the conventional three-term CV3(3) cluster
    jackknife for the minimum-wage application.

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
CV3(3) uses V_3,G + V_3,H - V_3,I, with jackknife components centered on
the full-sample OLS estimate. CV3max takes the maximum of this variance
and the two one-way jackknife variances. Both are returned by the current
repository version of summclust. Comparing CV1 with CV3(3) isolates the
jackknife adjustment; comparing CV3(3) with CV3max isolates the max procedure.
Inference uses min(G,H)-1 degrees of freedom. Negative conventional CV3(3)
variances produce missing standard errors and P values, without a fallback.

Reference: MacKinnon, Nielsen, and Webb, Jackknife Inference with Two-Way
Clustering, arXiv:2406.08880, Eq. (23).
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
* Retain the original six columns; append conventional CV3(3) SE/P.
matrix EXTENSION_TABLE_1 = J(6, 8, .)
matrix rownames EXTENSION_TABLE_1 = ///
    StateYear_Hours StateYear_Employed StateYear_Student ///
    RegionYear_Hours RegionYear_Employed RegionYear_Student
matrix colnames EXTENSION_TABLE_1 = ///
    beta CV1_se CV1_p WCR_p CV3max_se CV3max_p CV3_3_se CV3_3_p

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

        * All analytical estimators use the same fitted model. summclust
        * returns conventional CV3(3) separately from its max-SE results.
        quietly summclust `outcome' mw $REP_XVARS, ///
            fevar($REP_FEVARS) cluster(`clusters') nograph

        tempname b_extension
        matrix `b_extension' = r(b)

        local beta = `b_extension'[1,1]
        local degrees_freedom = r(df_r)
        local cv1_se = r(cv1_conventional_se)
        local cv3max_se = r(cv3_max_se)
        local cv3_3_var = r(cv3_conventional_var)
        local cv3_3_se = r(cv3_conventional_se)
        local clusters_g = r(G)
        local clusters_h = r(H)

        if `degrees_freedom' != min(`clusters_g', `clusters_h') - 1 {
            display as error "Unexpected two-way inference degrees of freedom."
            log close extension_table_1
            exit 459
        }

        * Use the returned inclusion-exclusion result directly. Never replace
        * a negative conventional variance with the max-SE adjustment.
        if `cv3_3_var' < 0 {
            local cv3_3_se = .
            display as text "CV3(3) variance is negative for `outcome', `design'; SE and P value are missing."
        }

        * Allow only roundoff in the required CV3max >= CV3(3) comparison.
        if `cv3_3_se' < . {
            local se_tolerance = 1e-12 * max(`cv3max_se', `cv3_3_se')
            if missing(`cv3max_se') | ///
                `cv3max_se' + `se_tolerance' < `cv3_3_se' {
                display as error "CV3max SE is below the conventional CV3(3) SE for `outcome', `design'."
                log close extension_table_1
                exit 459
            }
        }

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

        local cv3_3_p = .
        if `cv3_3_se' < . & `cv3_3_se' > 0 {
            local cv3_3_p = 2 * ttail(`degrees_freedom', ///
                abs(`beta' / `cv3_3_se'))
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
        matrix EXTENSION_TABLE_1[`row',7] = `cv3_3_se'
        matrix EXTENSION_TABLE_1[`row',8] = `cv3_3_p'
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
    G3 = ("CV3max SE") H3 = ("CV3max P value") ///
    I3 = ("CV3(3) SE") J3 = ("CV3(3) P value")
putexcel A3:J3, bold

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
putexcel A13 = ("CV3max maximizes the three-term and the two one-way jackknife variances.")
putexcel A14 = ("Requested WCR bootstrap replications:") B14 = (`boot_reps')
putexcel A15 = ("Inference degrees of freedom equal min(G,H)-1.")
putexcel A16 = ("CV3(3) is the conventional three-term jackknife: V_3,G + V_3,H - V_3,I.")
putexcel A17 = ("Negative CV3(3) variances have missing SE and P values; no max-SE fallback is applied.")
putexcel A18 = ("CV1 vs. CV3(3): jackknife adjustment. CV3(3) vs. CV3max: max-SE adjustment.")

* Basic workbook styling is applied here so rerunning this do-file preserves
* a readable standalone Excel table. Column widths can still be adjusted in
* Excel without affecting the results.
putexcel A1:J18, font(Arial, 10)
putexcel A1:J1, merge bold font(Arial, 14) vcenter
putexcel A3:J3, bold hcenter vcenter fpattern(solid, green) ///
    font(Arial, 10, white) border(all, thin, black)
putexcel A4:J9, border(bottom, thin, gray)
putexcel A11, bold
putexcel A12:J18, font(Arial, 10, gray)

* -----------------------------------------------------------------------------
* LaTeX export: concise paper table and data comments for presentation readers.
* The results matrix and Excel export retain all standard errors and P values.
* -----------------------------------------------------------------------------

capture file close extensiontable1tex
file open extensiontable1tex using ///
    "$TABLES/extension_table_1.tex", write replace text

file write extensiontable1tex ///
    "% Generated by code/extensions/01_extension_table_1.do." _n
file write extensiontable1tex ///
    "% Requested WCR bootstrap replications: `boot_reps'." _n
file write extensiontable1tex ///
    "% CV3(3) = V_3,G + V_3,H - V_3,I; negative variances have missing SE/P values (.)." _n
file write extensiontable1tex ///
    "% All analytical P values use Student's t with min(G,H)-1 degrees of freedom." _n
* Reserve equal space for stars so the four-decimal P values stay aligned.
file write extensiontable1tex ///
    "\providecommand{\ExtTableP}[2]{#1\rlap{\textsuperscript{#2}}\hspace{1.15em}}" _n
file write extensiontable1tex ///
    "\begin{tabular*}{\textwidth}{@{\extracolsep{\fill}}lr*{3}{r}@{\hspace{1.5em}}r@{}}" _n
file write extensiontable1tex "\toprule" _n
file write extensiontable1tex ///
    "& & \multicolumn{3}{c}{Analytical \(P\)-values} & " ///
    (char(92) + char(92)) _n
file write extensiontable1tex "\cmidrule(lr){3-5}" _n
file write extensiontable1tex ///
    "Outcome & \(\hat{\beta}\) & \(\mathrm{CV}_1^{(3)}\) & \(\mathrm{CV}_3^{(3)}\) & \(\mathrm{CV}_3^{(\max)}\) & WCR " ///
    (char(92) + char(92)) _n
file write extensiontable1tex "\midrule" _n

forvalues row = 1/6 {
    if `row' == 1 {
        file write extensiontable1tex ///
            "\multicolumn{6}{@{}l}{\textit{Panel A: State and year clustering}} " ///
            (char(92) + char(92)) _n
        file write extensiontable1tex "\addlinespace[0.25em]" _n
    }
    if `row' == 4 {
        file write extensiontable1tex "\midrule" _n
        file write extensiontable1tex ///
            "\multicolumn{6}{@{}l}{\textit{Panel B: Region and year clustering}} " ///
            (char(92) + char(92)) _n
        file write extensiontable1tex "\addlinespace[0.25em]" _n
    }

    local display_outcome "`outcome_`row''"
    if "`display_outcome'" == "Employed" local display_outcome "Employment"
    file write extensiontable1tex ///
        "`display_outcome' & " %9.4f (EXTENSION_TABLE_1[`row',1])

    * Display CV1(3), CV3(3), CV3(max), then WCR. Determine stars from
    * the unrounded matrix entries, before formatting to four decimals.
    foreach column in 3 8 6 4 {
        local p = EXTENSION_TABLE_1[`row',`column']
        local stars ""
        if `p' < 0.10 local stars "*"
        if `p' < 0.05 local stars "**"
        if `p' < 0.01 local stars "***"
        file write extensiontable1tex ///
            " & \ExtTableP{" %9.4f (`p') "}{`stars'}"
    }
    file write extensiontable1tex " " (char(92) + char(92)) _n
}

file write extensiontable1tex "\bottomrule" _n
file write extensiontable1tex "\end{tabular*}" _n

* Keep the original ten-column data schema for the presentation readers.
* These comments are not typeset; the full-precision values remain in Excel.
file write extensiontable1tex ///
    "% Data columns: clustering, outcome, beta, CV1_se, CV1_p, WCR_p, CV3max_se, CV3max_p, CV3_3_se, CV3_3_p." _n
forvalues row = 1/6 {
    file write extensiontable1tex ///
        "% Data: `clustering_`row'' & `outcome_`row'' & " ///
        %9.4f (EXTENSION_TABLE_1[`row',1]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',2]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',3]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',4]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',5]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',6]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',7]) " & " ///
        %9.4f (EXTENSION_TABLE_1[`row',8]) " " ///
        (char(92) + char(92)) _n
}

file close extensiontable1tex

display as result "Extension Table 1 completed."
display as text "Excel: $TABLES/extension_table_1.xlsx"
display as text "LaTeX: $TABLES/extension_table_1.tex"
display as text "Log: $LOGS/extension_table_1.log"

log close extension_table_1
