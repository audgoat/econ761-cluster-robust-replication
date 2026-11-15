/*******************************************************************************
02_extension_table_2.do

Purpose:
    Re-estimate the two binary outcomes from the minimum-wage application
    using logit and compare conventional and newer cluster-robust inference.

The extension numbering is independent of the replication numbering:
    code/extensions/01_extension_table_1.do
    code/extensions/02_extension_table_2.do

Run this file through code/00_master.do.

Outputs:
    output/tables/extension_table_2.xlsx
    output/tables/extension_table_2.tex
    output/logs/extension_table_2.log

Rows:
    Employment and student status, with one-way clustering by state or region.

Columns:
    LPM coefficient, logit coefficient, logit average marginal effect (AME),
    and P-values based on CV1, CV3L, CV3, WCLR-C, and WCLR-S.

Notes:
    logitjack currently accepts one clustering variable. State and region
    results are therefore reported separately rather than as two-way results.
    CV3 requires repeatedly estimating the nonlinear model after deleting one
    cluster and can be slow. Define global EXT_LOGIT_CV3 0 before running this
    file to omit CV3 while developing the code; the final table should use 1.
*******************************************************************************/

// // For a quick preliminary run - choose these globals, otherwise refer to the master
// global EXT_B 99
// global EXT_LOGIT_CV3 1
// global EXT_LOGIT_SAMPLE 1


version 16.0
set more off

if "$TABLES" == "" | "$LOGS" == "" | "$CSV_EMPOP" == "" | ///
    "$REP_XVARS" == "" | "$REP_FEVARS" == "" | ///
    "$REP_CONTROLS" == "" {
    display as error "Run code/00_master.do first to define the project globals."
    exit 198
}

capture log close extension_table_2
log using "$LOGS/extension_table_2.log", ///
    name(extension_table_2) text replace

capture which logitjack
if _rc {
    display as error "The logitjack package is required."
    display as error "Install it with: ssc install logitjack"
    log close extension_table_2
    exit 199
}

local boot_reps $REP_B
if "$EXT_B" != "" local boot_reps $EXT_B

if missing(`boot_reps') | `boot_reps' <= 0 {
    display as error "Define REP_B or EXT_B as a positive number of bootstrap replications."
    log close extension_table_2
    exit 198
}

local include_cv3 = 1
if "$EXT_LOGIT_CV3" != "" local include_cv3 = $EXT_LOGIT_CV3

if !inlist(`include_cv3', 0, 1) {
    display as error "EXT_LOGIT_CV3 must be either 0 or 1."
    log close extension_table_2
    exit 198
}

local jackknife_option ""
if `include_cv3' == 1 local jackknife_option "jackknife"

set seed $REP_SEED
insheet using "$CSV_EMPOP", clear

* Optional development-only sample. For example, defining
* EXT_LOGIT_SAMPLE=1 uses a random 1 percent sample. Leave the global empty for
* the final analysis so the full sample is used.
if "$EXT_LOGIT_SAMPLE" != "" {
    local sample_percent $EXT_LOGIT_SAMPLE
    if missing(`sample_percent') | `sample_percent' <= 0 | ///
        `sample_percent' > 100 {
        display as error "EXT_LOGIT_SAMPLE must be in (0,100]."
        log close extension_table_2
        exit 198
    }
    sample `sample_percent'
    display as text "Development sample: `sample_percent'% of observations."
}

* Rows 1-2: state clustering. Rows 3-4: region clustering.
* Columns: LPM beta, logit beta, AME, and five P-values.
matrix EXTENSION_TABLE_2 = J(4, 8, .)
matrix rownames EXTENSION_TABLE_2 = ///
    State_Employed State_Student Region_Employed Region_Student
matrix colnames EXTENSION_TABLE_2 = ///
    LPM_beta Logit_beta AME CV1_p CV3L_p CV3_p WCLRC_p WCLRS_p

local lpm_beta_1 = .
local lpm_beta_2 = .
local logit_beta_1 = .
local logit_beta_2 = .
local ame_1 = .
local ame_2 = .

local outcome_number = 0

foreach outcome in empop student {
    local outcome_number = `outcome_number' + 1

    * The LPM estimate provides the functional-form benchmark.
    quietly regress `outcome' mw $REP_CONTROLS
    local lpm_beta_`outcome_number' = _b[mw]

    * Obtain the logit point estimate and its average marginal effect once.
    * These do not depend on the choice of variance estimator or clustering.
    quietly logit `outcome' mw $REP_CONTROLS
    local logit_beta_`outcome_number' = _b[mw]

    tempname ame_result
    quietly margins, dydx(mw) predict(pr)
    matrix `ame_result' = r(b)
    local ame_`outcome_number' = `ame_result'[1,1]

    foreach cluster_variable in statefip region {
        if "`cluster_variable'" == "statefip" {
            local row = `outcome_number'
            local cluster_label "State"
        }
        else {
            local row = `outcome_number' + 2
            local cluster_label "Region"
        }

        display as text _newline ///
            "Logit outcome: `outcome'; clustering: `cluster_label'."

        capture noisily logitjack `outcome' mw $REP_XVARS, ///
            fevar($REP_FEVARS) cluster(`cluster_variable') ///
            bootstrap reps(`boot_reps') `jackknife_option'

        local logitjack_rc = _rc
        if `logitjack_rc' {
            display as error ///
                "logitjack failed for `outcome' clustered by `cluster_variable'."
            log close extension_table_2
            exit `logitjack_rc'
        }

        tempname cv_results bootstrap_results
        matrix `cv_results' = cvtable
        matrix `bootstrap_results' = bootstuff

        local cv1_p = `cv_results'[1,4]
        local cv3_p = .

        if `include_cv3' == 1 {
            local cv3_p = `cv_results'[2,4]
            local cv3l_p = `cv_results'[3,4]
        }
        else {
            local cv3l_p = `cv_results'[2,4]
        }

        local wclrc_p = `bootstrap_results'[1,4]
        local wclrs_p = `bootstrap_results'[2,4]

        matrix EXTENSION_TABLE_2[`row',1] = ///
            `lpm_beta_`outcome_number''
        matrix EXTENSION_TABLE_2[`row',2] = ///
            `logit_beta_`outcome_number''
        matrix EXTENSION_TABLE_2[`row',3] = ///
            `ame_`outcome_number''
        matrix EXTENSION_TABLE_2[`row',4] = `cv1_p'
        matrix EXTENSION_TABLE_2[`row',5] = `cv3l_p'
        matrix EXTENSION_TABLE_2[`row',6] = `cv3_p'
        matrix EXTENSION_TABLE_2[`row',7] = `wclrc_p'
        matrix EXTENSION_TABLE_2[`row',8] = `wclrs_p'
    }
}

matrix list EXTENSION_TABLE_2, format(%10.4f)

local clustering_1 "State"
local clustering_2 "State"
local clustering_3 "Region"
local clustering_4 "Region"

local outcome_1 "Employed"
local outcome_2 "Student"
local outcome_3 "Employed"
local outcome_4 "Student"

* -----------------------------------------------------------------------------
* Excel export
* -----------------------------------------------------------------------------

putexcel set "$TABLES/extension_table_2.xlsx", replace
putexcel A1 = ("Extension Table 2. Logit robustness check")
putexcel A3 = ("Clustering") B3 = ("Outcome") ///
    C3 = ("LPM beta") D3 = ("Logit beta") E3 = ("Logit AME") ///
    F3 = ("CV1 P value") G3 = ("CV3L P value") ///
    H3 = ("CV3 P value") I3 = ("WCLR-C P value") ///
    J3 = ("WCLR-S P value")

forvalues row = 1/4 {
    local excel_row = `row' + 3
    putexcel A`excel_row' = ("`clustering_`row''") ///
        B`excel_row' = ("`outcome_`row''")
}

putexcel C4 = matrix(EXTENSION_TABLE_2), nformat("0.0000")
putexcel A9 = ("Notes:")
putexcel A10 = ("AME is the average marginal effect of the minimum wage.")
putexcel A11 = ("CV3L is the linearized cluster-jackknife estimator.")
putexcel A12 = ("WCLR-C and WCLR-S are restricted logit wild cluster bootstraps.")
putexcel A13 = ("Bootstrap replications:") B13 = (`boot_reps')
putexcel A14 = ("Full CV3 calculated:") B14 = (`include_cv3')

putexcel A1:J14, font(Arial, 10)
putexcel A1:J1, merge bold font(Arial, 14) vcenter
putexcel A3:J3, bold hcenter vcenter fpattern(solid, green) ///
    font(Arial, 10, white) border(all, thin, black)
putexcel A4:J7, border(bottom, thin, gray)
putexcel A9, bold
putexcel A10:J14, font(Arial, 10, gray)

* -----------------------------------------------------------------------------
* LaTeX export: tabular fragment for the paper and presentation
* -----------------------------------------------------------------------------

capture file close extensiontable2tex
file open extensiontable2tex using ///
    "$TABLES/extension_table_2.tex", write replace text

file write extensiontable2tex ///
    "% Generated by code/extensions/02_extension_table_2.do." _n
file write extensiontable2tex ///
    "% Bootstrap replications: `boot_reps'; CV3: `include_cv3'." _n
file write extensiontable2tex ///
    "\begin{tabular}{@{}llrrrrrrrr@{}}" _n
file write extensiontable2tex "\toprule" _n
file write extensiontable2tex ///
    "Clustering & Outcome & LPM \(\widehat{\beta}\) & Logit \(\widehat{\beta}\) & AME & CV\(_1\) \(P\) & CV\(_{3L}\) \(P\) & CV\(_3\) \(P\) & WCLR-C \(P\) & WCLR-S \(P\) " ///
    (char(92) + char(92)) _n
file write extensiontable2tex "\midrule" _n

forvalues row = 1/4 {
    if `row' == 3 {
        file write extensiontable2tex "\addlinespace[0.35em]" _n
    }

    file write extensiontable2tex ///
        "`clustering_`row'' & `outcome_`row'' & " ///
        %9.4f (EXTENSION_TABLE_2[`row',1]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',2]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',3]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',4]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',5]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',6]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',7]) " & " ///
        %9.4f (EXTENSION_TABLE_2[`row',8]) " " ///
        (char(92) + char(92)) _n
}

file write extensiontable2tex "\bottomrule" _n
file write extensiontable2tex "\end{tabular}" _n
file close extensiontable2tex

display as result "Extension Table 2 completed."
display as text "Excel: $TABLES/extension_table_2.xlsx"
display as text "LaTeX: $TABLES/extension_table_2.tex"
display as text "Log: $LOGS/extension_table_2.log"

log close extension_table_2
