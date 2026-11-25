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

Panels:
    A. LPM coefficient and logit average marginal effect (AME), with clustered
       standard errors on a common estimation sample. Both are in percentage
       points per dollar of minimum wage.
    B. Logit coefficient (log odds) and CV1, CV3L, CV3, WCLR-C, and WCLR-S P-values.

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
local sample_note "Full input sample"
if "$EXT_LOGIT_SAMPLE" != "" {
    local sample_percent $EXT_LOGIT_SAMPLE
    if missing(`sample_percent') | `sample_percent' <= 0 | ///
        `sample_percent' > 100 {
        display as error "EXT_LOGIT_SAMPLE must be in (0,100]."
        log close extension_table_2
        exit 198
    }
    sample `sample_percent'
    local sample_note "Random `sample_percent'% of input sample"
    display as text "Development sample: `sample_percent'% of observations."
}

* Rows 1-2: state clustering. Rows 3-4: region clustering.
matrix EXTENSION_TABLE_2_EFFECTS = J(4, 6, .)
matrix EXTENSION_TABLE_2 = J(4, 6, .)
local row_names State_Employed State_Student Region_Employed Region_Student
matrix rownames EXTENSION_TABLE_2_EFFECTS = `row_names'
matrix rownames EXTENSION_TABLE_2 = `row_names'
matrix colnames EXTENSION_TABLE_2_EFFECTS = LPM_pp LPM_se_pp AME_pp AME_se_pp N G
matrix colnames EXTENSION_TABLE_2 = Logit_beta CV1_p CV3L_p CV3_p WCLRC_p WCLRS_p

local outcome_number = 0
foreach outcome in empop student {
    local ++outcome_number
    foreach cluster_variable in statefip region {
        local row = `outcome_number'
        if "`cluster_variable'" == "region" local row = `row' + 2

        display as text _newline ///
            "Outcome: `outcome'; clustering: `cluster_variable'."

        preserve
        * Use the same pool for both clustering definitions. Then use logit's
        * actual estimation sample for all calculations in this row.
        quietly keep if !missing(statefip, region)
        quietly logit `outcome' mw $REP_CONTROLS, vce(cluster `cluster_variable')
        if e(converged) != 1 | missing(_se[mw]) | _se[mw] <= 0 {
            display as error "The logit slope is unavailable or the model did not converge."
            restore
            log close extension_table_2
            exit 498
        }
        local logit_beta = _b[mw]
        local observations = e(N)
        local clusters = e(N_clust)
        tempvar analysis_sample
        quietly generate byte `analysis_sample' = e(sample)

        * The delta method uses the clustered covariance matrix from logit.
        tempname margins_table
        quietly margins, dydx(mw) predict(pr)
        matrix `margins_table' = r(table)
        local ame = `margins_table'[1,1]
        local ame_se = `margins_table'[2,1]

        quietly keep if `analysis_sample'
        quietly regress `outcome' mw $REP_CONTROLS, vce(cluster `cluster_variable')
        if e(N) != `observations' | e(N_clust) != `clusters' | ///
            missing(_se[mw], `ame', `ame_se') | _se[mw] <= 0 | `ame_se' <= 0 {
            display as error "The matched sample or a probability-scale standard error is unavailable."
            restore
            log close extension_table_2
            exit 498
        }
        matrix EXTENSION_TABLE_2_EFFECTS[`row',1] = ///
            (100*_b[mw], 100*_se[mw], 100*`ame', 100*`ame_se', `observations', `clusters')

        * Run the logit inference comparison on the same observations.
        capture noisily logitjack `outcome' mw $REP_XVARS, ///
            fevar($REP_FEVARS) cluster(`cluster_variable') ///
            bootstrap reps(`boot_reps') `jackknife_option'
        local logitjack_rc = _rc
        restore

        if `logitjack_rc' {
            display as error ///
                "logitjack failed for `outcome' clustered by `cluster_variable'."
            log close extension_table_2
            exit `logitjack_rc'
        }

        tempname cv_results bootstrap_results
        matrix `cv_results' = cvtable
        matrix `bootstrap_results' = bootstuff
        if missing(`cv_results'[1,1]) | ///
            abs(`cv_results'[1,1] - `logit_beta') > 1e-6 * max(1, abs(`logit_beta')) {
            display as error "The logit and logitjack coefficient estimates differ."
            log close extension_table_2
            exit 498
        }

        local cv3_p = .
        local cv3l_row = 2
        if `include_cv3' == 1 {
            local cv3_p = `cv_results'[2,4]
            local cv3l_row = 3
        }
        matrix EXTENSION_TABLE_2[`row',1] = ///
            (`logit_beta', `cv_results'[1,4], `cv_results'[`cv3l_row',4], ///
            `cv3_p', `bootstrap_results'[1,4], `bootstrap_results'[2,4])
    }
}

matrix list EXTENSION_TABLE_2_EFFECTS, format(%12.4f)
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
putexcel A3 = ("Panel A. Probability effects (percentage points per dollar)")
putexcel A4 = ("Clustering") B4 = ("Outcome") C4 = ("LPM effect") ///
    D4 = ("LPM SE") E4 = ("Logit AME") F4 = ("AME SE") ///
    G4 = ("Observations") H4 = ("Clusters")

putexcel A10 = ("Panel B. Inference for the logit coefficient")
putexcel A11 = ("Clustering") B11 = ("Outcome") C11 = ("Logit coef.") ///
    D11 = ("CV1 P") E11 = ("CV3L P") F11 = ("CV3 P") ///
    G11 = ("WCLR-C P") H11 = ("WCLR-S P")

forvalues row = 1/4 {
    local effects_row = `row' + 4
    local logit_row = `row' + 11
    putexcel A`effects_row' = ("`clustering_`row''") ///
        B`effects_row' = ("`outcome_`row''") ///
        A`logit_row' = ("`clustering_`row''") ///
        B`logit_row' = ("`outcome_`row''")
}

putexcel C5 = matrix(EXTENSION_TABLE_2_EFFECTS), nformat("0.000")
putexcel G5:H8, nformat("#,##0")
putexcel C12 = matrix(EXTENSION_TABLE_2), nformat("0.0000")

putexcel A17 = ("Sample: `sample_note'. Bootstrap draws: `boot_reps'. Exact CV3 requested: `include_cv3'.")
putexcel A18 = ("A: Both models use the same observations and clustering. AME = average marginal effect.")
putexcel A19 = ("A: AME SE uses the delta method with the clustered logit covariance matrix.")
putexcel A20 = ("B: Coefficients are in log odds. P-values test the logit coefficient against zero.")
putexcel A21 = ("B: CV3L is the linearized jackknife. WCLR-C and WCLR-S are restricted logit bootstraps.")
putexcel A22 = ("Blank numeric cells indicate unavailable or unrequested results.")

putexcel A1:H22, font(Arial, 10)
putexcel A1:H1, merge bold font(Arial, 14) vcenter
putexcel A3:H3, merge bold
putexcel A10:H10, merge bold
foreach header_row in 4 11 {
    putexcel A`header_row':H`header_row', bold hcenter vcenter ///
        fpattern(solid, green) font(Arial, 10, white)
}
forvalues note_row = 17/22 {
    putexcel A`note_row':H`note_row', merge font(Arial, 10, gray)
}
putexcel clear

* Keep the exported columns readable on subsequent runs.
local table_workbook "$TABLES/extension_table_2.xlsx"
tempname excel_book
mata:
    `excel_book' = xl()
    `excel_book'.load_book(st_local("table_workbook"))
    `excel_book'.set_mode("open")
    `excel_book'.set_sheet("Sheet1")
    `excel_book'.set_column_width(1, 8, 15)
    `excel_book'.close_book()
end
mata: mata drop `excel_book'

* -----------------------------------------------------------------------------
* LaTeX export: a single tabular fragment for the paper and slides
* -----------------------------------------------------------------------------

tempname tex
file open `tex' using "$TABLES/extension_table_2.tex", write replace text
local row_break = char(92) + char(92)
file write `tex' "% Generated by code/extensions/02_extension_table_2.do." _n
file write `tex' "% Sample: `sample_note'. Bootstrap draws: `boot_reps'. Exact CV3 requested: `include_cv3'." _n
file write `tex' "\begin{tabular}{@{}llrrrrrr@{}}" _n
file write `tex' "\toprule" _n
file write `tex' ///
    "\multicolumn{8}{@{}l}{\textit{Panel A. Probability effects (pp per dollar)}}" ///
    " `row_break'" _n
file write `tex' "Clustering & Outcome & LPM effect & LPM SE & Logit AME & AME SE & \(N\) & \(G\)" ///
    " `row_break'" _n
file write `tex' "\midrule" _n

forvalues row = 1/4 {
    file write `tex' "`clustering_`row'' & `outcome_`row'' & " ///
        %9.3f (EXTENSION_TABLE_2_EFFECTS[`row',1]) " & " ///
        %9.3f (EXTENSION_TABLE_2_EFFECTS[`row',2]) " & " ///
        %9.3f (EXTENSION_TABLE_2_EFFECTS[`row',3]) " & " ///
        %9.3f (EXTENSION_TABLE_2_EFFECTS[`row',4]) " & " ///
        %9.0f (EXTENSION_TABLE_2_EFFECTS[`row',5]) " & " ///
        %9.0f (EXTENSION_TABLE_2_EFFECTS[`row',6]) " `row_break'" _n
}

file write `tex' "\midrule" _n
file write `tex' ///
    "\multicolumn{8}{@{}l}{\textit{Panel B. Inference for the logit coefficient}}" ///
    " `row_break'" _n
file write `tex' ///
    "Clustering & Outcome & Logit \(\widehat{\beta}\) & CV\(_1\) \(P\) & CV\(_{3L}\) \(P\) & CV\(_3\) \(P\) & WCLR-C \(P\) & WCLR-S \(P\)" ///
    " `row_break'" _n
file write `tex' "\midrule" _n

forvalues row = 1/4 {
    file write `tex' "`clustering_`row'' & `outcome_`row''"
    forvalues column = 1/6 {
        file write `tex' " & " %9.4f (EXTENSION_TABLE_2[`row',`column'])
    }
    file write `tex' " `row_break'" _n
}

file write `tex' "\bottomrule" _n "\end{tabular}" _n
file close `tex'

display as result "Extension Table 2 completed."
display as text "Excel: $TABLES/extension_table_2.xlsx"
display as text "LaTeX: $TABLES/extension_table_2.tex"
display as text "Log: $LOGS/extension_table_2.log"
log close extension_table_2
