/*******************************************************************************
03_table_3.do

Replicate Table 3: summary statistics for cluster heterogeneity.
MacKinnon, Nielsen, and Webb (2023), Journal of Econometrics, pp. 272-299.

Run after 00_master.do has defined the paths and REP_CONTROLS.
This file loads its own data and does not need Table 1 results in memory.

Outputs:
    output/tables/table_3.xlsx
    output/tables/table_3.tex   (a tabular fragment for the manuscript)
    output/logs/table_3.log

Implementation:
    The published table reports G, Gstar_beta(0), and cluster-size summaries.
    Gstar_beta(0) = 1 / sum_g(partial_leverage_g^2).
    Partial leverage is the cluster's share of the squared residuals from an
    auxiliary regression of mw on the OTHER regressors, including fixed effects.
    This is the same diagnostic as summclust's Gstar(0), computed using ordinary
    Stata commands. It does not change the economic specification.

    FWL gives the same residualized mw whether state effects are removed first
    (as in the paper's Table 3 note) or included with the other controls here.
    This equivalence is used for Gstar(0) only, not for any jackknife variance.
    No extra packages, Mata, bootstrap draws, or random seeds are needed.
*******************************************************************************/

version 16.0
set more off

if "$TABLES" == "" | "$LOGS" == "" | "$CSV_HOURS" == "" | ///
    "$CSV_EMPOP" == "" | "$REP_CONTROLS" == "" {
    display as error "Run 00_master.do first to define the paths and controls."
    exit 198
}

capture log close table3
log using "$LOGS/table_3.log", name(table3) text replace

* ------------------------------------------------------------
* 1. Calculate the two panels
* ------------------------------------------------------------

tempvar model_sample mw_residual mw_squared

foreach panel in HOURS EMPSTUDENT {

    if "`panel'" == "HOURS" {
        insheet using "$CSV_HOURS", clear
        local outcome hours2
    }
    else {
        insheet using "$CSV_EMPOP", clear
        local outcome empop
    }

    * Use the estimation sample of the same model as Table 1.
    quietly regress `outcome' mw $REP_CONTROLS
    generate byte `model_sample' = e(sample)
    scalar T3_N_`panel' = e(N)

    * The paper combines Employment and Student in a single panel.
    * Verify that both models actually use the same observations.
    if "`panel'" == "EMPSTUDENT" {
        quietly regress student mw $REP_CONTROLS
        assert e(sample) == `model_sample'
    }

    keep if `model_sample'
    assert !missing(styear, statefip, year, region)

    * Auxiliary regression: remove all OTHER regressors from mw.
    * These residuals measure the identifying variation in minimum wages.
    quietly regress mw $REP_CONTROLS
    assert e(rss) > 0 & e(rss) < .
    predict double `mw_residual', residuals
    generate double `mw_squared' = `mw_residual'^2

    matrix T3_`panel' = J(4, 8, .)
    matrix rownames T3_`panel' = State_year State Year Region
    matrix colnames T3_`panel' = G Gstar0 Mean_Ng Min_Ng Q1_Ng Median_Ng Q3_Ng Max_Ng

    local row = 0
    foreach cluster in styear statefip year region {
        local row = `row' + 1
        preserve

        * One observation per cluster: its size and squared mw residuals.
        collapse (count) Ng = mw (sum) mw_ss = `mw_squared', by(`cluster')
        matrix T3_`panel'[`row',1] = _N

        * Cluster partial leverages add to one.
        quietly summarize mw_ss, meanonly
        generate double partial_leverage = mw_ss / r(sum)
        generate double partial_leverage_sq = partial_leverage^2
        quietly summarize partial_leverage_sq, meanonly
        matrix T3_`panel'[`row',2] = 1 / r(sum)

        * Each cluster receives equal weight in these size summaries.
        quietly summarize Ng, detail
        matrix T3_`panel'[`row',3] = r(mean)
        matrix T3_`panel'[`row',4] = r(min)
        matrix T3_`panel'[`row',5] = r(p25)
        matrix T3_`panel'[`row',6] = r(p50)
        matrix T3_`panel'[`row',7] = r(p75)
        matrix T3_`panel'[`row',8] = r(max)

        restore
    }
}

display as text "Hours sample size: " %12.0fc scalar(T3_N_HOURS)
matrix list T3_HOURS, format(%12.1f)
display as text "Employment/Student sample size: " %12.0fc scalar(T3_N_EMPSTUDENT)
matrix list T3_EMPSTUDENT, format(%12.1f)

* ------------------------------------------------------------
* 2. One Excel workbook with both panels
* ------------------------------------------------------------

local cluster_label_1 "State-year"
local cluster_label_2 "State"
local cluster_label_3 "Year"
local cluster_label_4 "Region"

putexcel set "$TABLES/table_3.xlsx", replace
putexcel A1 = ("Table 3. Summary statistics for cluster heterogeneity")
putexcel A3 = ("Hours data: N") B3 = (scalar(T3_N_HOURS))
putexcel A10 = ("Employment and student data: N") B10 = (scalar(T3_N_EMPSTUDENT))

foreach header_row in 4 11 {
    putexcel A`header_row' = ("Clustering") B`header_row' = ("G") ///
        C`header_row' = ("G* beta (0)") D`header_row' = ("Mean Ng") ///
        E`header_row' = ("Min.") F`header_row' = ("1st quart.") ///
        G`header_row' = ("Median") H`header_row' = ("3rd quart.") ///
        I`header_row' = ("Max.")
    putexcel A`header_row':I`header_row', bold
}

putexcel B5 = matrix(T3_HOURS), nformat("#,##0")
putexcel B12 = matrix(T3_EMPSTUDENT), nformat("#,##0")
putexcel C5:C8, nformat("0.0")
putexcel C12:C15, nformat("0.0")
putexcel B3, nformat("#,##0")
putexcel B10, nformat("#,##0")

forvalues row = 1/4 {
    local excel_hours = `row' + 4
    local excel_shared = `row' + 11
    putexcel A`excel_hours' = ("`cluster_label_`row''") ///
        A`excel_shared' = ("`cluster_label_`row''")
}

putexcel A17 = ("G*: effective number of clusters for the minimum-wage coefficient at rho = 0.")
putexcel A18 = ("Cluster sizes are summarized across clusters with equal weight.")
putexcel A19 = ("Displayed values follow the paper's rounding; underlying Excel values retain full precision.")

* ------------------------------------------------------------
* 3. One LaTeX tabular fragment with both panels
* ------------------------------------------------------------

capture file close table3tex
file open table3tex using "$TABLES/table_3.tex", write replace text
file write table3tex "% Generated by code/replication/03_table_3.do." _n
file write table3tex "% This fragment contains the tabular only; the manuscript supplies caption and notes." _n
file write table3tex "\begin{tabular}{@{}lrrrrrrrr@{}}" _n
file write table3tex "\toprule" _n
file write table3tex "Clustering & \(G\) & \(G_\beta^*(0)\) & Mean \(N_g\) & Min. & Q1 & Median & Q3 & Max. " ///
    (char(92) + char(92)) _n
file write table3tex "\midrule" _n

foreach panel in HOURS EMPSTUDENT {
    if "`panel'" == "HOURS" {
        local panel_title "Hours data"
    }
    else {
        local panel_title "Employment and student data"
        file write table3tex "\addlinespace" _n
    }

    file write table3tex "\multicolumn{9}{l}{\textit{`panel_title': \(N\) = " ///
        %12.0fc (scalar(T3_N_`panel')) "}} " (char(92) + char(92)) _n

    forvalues row = 1/4 {
        file write table3tex "`cluster_label_`row'' & " ///
            %6.0f (T3_`panel'[`row',1]) " & " ///
            %6.1f (T3_`panel'[`row',2]) " & " ///
            %12.0fc (T3_`panel'[`row',3]) " & " ///
            %12.0fc (T3_`panel'[`row',4]) " & " ///
            %12.0fc (T3_`panel'[`row',5]) " & " ///
            %12.0fc (T3_`panel'[`row',6]) " & " ///
            %12.0fc (T3_`panel'[`row',7]) " & " ///
            %12.0fc (T3_`panel'[`row',8]) " " (char(92) + char(92)) _n
    }
}

file write table3tex "\bottomrule" _n
file write table3tex "\end{tabular}" _n
file close table3tex

* ------------------------------------------------------------
* 4. Compare the computed results with the published table
* Targets below are used ONLY for validation, never for the exports.
* ------------------------------------------------------------

matrix TABLE3 = (T3_HOURS \ T3_EMPSTUDENT)
matrix rownames TABLE3 = Hours_StateYear Hours_State Hours_Year Hours_Region ///
    EmpStudent_StateYear EmpStudent_State EmpStudent_Year EmpStudent_Region

matrix T3_PUBLISHED = ( ///
    765, 79.4,    644,     6,   176,    480,    860,   3052 \ ///
     51, 16.2,   9663,   258,  2495,   7082,  13481,  35995 \ ///
     15,  6.6,  32855, 28262, 28839,  30733,  40224,  40394 \ ///
      9,  7.5,  54759, 27849, 37396,  50489,  65389,  96337 \ ///
    765, 66.0,   2002,    42,   524,   1413,   2426,  10794 \ ///
     51, 13.1,  30027,   927,  7363,  22845,  37020, 144914 \ ///
     15,  6.5, 102091, 92701, 95589, 102319, 108858, 110528 \ ///
      9,  7.0, 170151, 74172,104703, 181767, 208099, 291955 )

local differences = 0
forvalues row = 1/8 {
    forvalues col = 1/8 {
        local unit = cond(`col' == 2, 0.1, 1)
        if abs(round(TABLE3[`row',`col'], `unit') - T3_PUBLISHED[`row',`col']) > 0.000001 {
            local differences = `differences' + 1
            display as error "Difference in row `row', column `col': computed " ///
                %12.1f (TABLE3[`row',`col']) "; published " ///
                %12.1f (T3_PUBLISHED[`row',`col'])
        }
    }
}

if scalar(T3_N_HOURS) != 492827 | scalar(T3_N_EMPSTUDENT) != 1531360 {
    local differences = `differences' + 1
    display as error "Estimation sample size differs from the published table."
}

if `differences' == 0 {
    display as result "Table 3 checks passed: sample sizes and all 64 displayed cells match."
}
else {
    display as error "Review the differences above before treating Table 3 as replicated."
}

display as text "Excel saved to: $TABLES/table_3.xlsx"
display as text "LaTeX saved to: $TABLES/table_3.tex"
log close table3
