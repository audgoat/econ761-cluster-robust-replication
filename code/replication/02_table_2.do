/*******************************************************************************
02_table_2.do

Purpose: Replicate Table 2, which reports the MacKinnon-Nielsen-Webb
score-variance tests for the level of clustering.

Run this script through 00_master.do so the shared paths, controls, seed, and
number of bootstrap replications are defined. The authors' MNWTEST.do file is
loaded unchanged from code/original/.

Important: The published table reports one-sided P values. MNWTEST.do reports
a two-sided scalar-test P value, so this script constructs the published
upper-tail asymptotic and bootstrap P values from the stored test statistics.
*******************************************************************************/

capture log close table2
log using "$LOGS/table_2.log", name(table2) text replace

set seed $REP_SEED

// global REP_B        2  // setting rep to a smaller number because original number took forever


* Load the authors' test programs into memory without modifying their source.
quietly do "$ORIGINAL/MNWTEST.do"

* Six clustering comparisons x three statistics, for three outcomes.
matrix TABLE2 = J(18, 3, .)
matrix colnames TABLE2 = Hours Employed Student
matrix rownames TABLE2 = ///
    None_StateYear_tau  None_StateYear_p  None_StateYear_boot ///
    None_State_tau      None_State_p      None_State_boot ///
    None_Region_tau     None_Region_p     None_Region_boot ///
    StateYear_State_tau StateYear_State_p StateYear_State_boot ///
    StateYear_Region_tau StateYear_Region_p StateYear_Region_boot ///
    State_Region_tau    State_Region_p    State_Region_boot

* Null and alternative clustering levels for the six tests in Table 2.
local nullvars "newid newid newid styear styear statefip"
local altvars  "styear statefip region statefip region region"

* ------------------------------------------------------------
* Estimate the six tests for Hours, Employed, and Student.
* ------------------------------------------------------------

forvalues column = 1/3 {

    if `column' == 1 {
        import delimited using "$CSV_HOURS", clear
        generate long newid = _n
        local outcome "hours2"
        local outcome_label "Hours"
    }
    else if `column' == 2 {
        import delimited using "$CSV_EMPOP", clear
        generate long newid = _n
        local outcome "empop"
        local outcome_label "Employed"
    }
    else {
        * The Student outcome uses the same data already loaded for Employed.
        local outcome "student"
        local outcome_label "Student"
    }

    display as text _newline "Table 2 outcome: `outcome_label'"

    forvalues test = 1/6 {
        local nullvar : word `test' of `nullvars'
        local altvar  : word `test' of `altvars'

        MNWTEST `outcome' mw "$REP_CONTROLS" ///
            `nullvar' `altvar' $REP_B

        local tau = r(tau)

        * The alternatives in Table 2 are one-sided: a coarser clustering
        * level should produce greater score variation than the null level.
        local asymptotic_p = normal(-`tau')

        local bootstrap_p = .
        if $REP_B > 0 {
            * MNWTEST leaves the observed statistic in tauhat and the
            * bootstrap statistics in tau_star. Use the upper-tail share.
            mata: st_numscalar("__table2_boot_p", ///
                colsum(tau_star :>= tauhat[1,1]) / rows(tau_star))
            local bootstrap_p = scalar(__table2_boot_p)
            capture scalar drop __table2_boot_p
        }

        local firstrow = 3 * (`test' - 1) + 1
        matrix TABLE2[`firstrow',     `column'] = `tau'
        matrix TABLE2[`firstrow' + 1, `column'] = `asymptotic_p'
        matrix TABLE2[`firstrow' + 2, `column'] = `bootstrap_p'
    }
}

matrix list TABLE2, format(%9.4f)

* Put tests 1-3 beside tests 4-6, as in the published table.
matrix TABLE2_WIDE = (TABLE2[1..9,1..3], TABLE2[10..18,1..3])
matrix colnames TABLE2_WIDE = ///
    Hours_left Employed_left Student_left ///
    Hours_right Employed_right Student_right
matrix rownames TABLE2_WIDE = ///
    Panel1_tau Panel1_p Panel1_boot ///
    Panel2_tau Panel2_p Panel2_boot ///
    Panel3_tau Panel3_p Panel3_boot

* ------------------------------------------------------------
* Excel export
* ------------------------------------------------------------

putexcel set "$TABLES/table_2.xlsx", replace
putexcel A1 = matrix(TABLE2_WIDE), names nformat("0.0000")

* ------------------------------------------------------------
* LaTeX export
* The output is a tabular fragment for inclusion in the paper.
* ------------------------------------------------------------

local left_1  "\(H_{\mathrm{none}}\) vs. \(H_{\mathrm{state-year}}\)"
local left_2  "\(H_{\mathrm{none}}\) vs. \(H_{\mathrm{state}}\)"
local left_3  "\(H_{\mathrm{none}}\) vs. \(H_{\mathrm{region}}\)"
local right_1 "\(H_{\mathrm{state-year}}\) vs. \(H_{\mathrm{state}}\)"
local right_2 "\(H_{\mathrm{state-year}}\) vs. \(H_{\mathrm{region}}\)"
local right_3 "\(H_{\mathrm{state}}\) vs. \(H_{\mathrm{region}}\)"

local stat_1 "\(\widehat{\tau}\) statistic"
local stat_2 "\(P\) value, asymptotic"
local stat_3 "\(P\) value, bootstrap"

capture file close table2tex
file open table2tex using "$TABLES/table_2.tex", write replace text

file write table2tex "% Generated by code/replication/02_table_2.do; edit the do-file to change this table." _n
file write table2tex "% Published inference is one-sided; bootstrap replications: $REP_B." _n
file write table2tex "\begin{tabular}{@{}lrrrrrr@{}}" _n
file write table2tex "\toprule" _n
file write table2tex "Statistic & Hours & Employed & Student & Hours & Employed & Student " ///
    (char(92) + char(92)) _n
file write table2tex "\midrule" _n

forvalues panel = 1/3 {
    file write table2tex " & \multicolumn{3}{c}{`left_`panel''} & " ///
        "\multicolumn{3}{c}{`right_`panel''} " ///
        (char(92) + char(92)) _n
    file write table2tex "\cmidrule(lr){2-4}\cmidrule(lr){5-7}" _n

    forvalues statistic = 1/3 {
        local matrixrow = 3 * (`panel' - 1) + `statistic'

        file write table2tex "`stat_`statistic'' & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',1]) " & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',2]) " & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',3]) " & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',4]) " & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',5]) " & " ///
            %9.4f (TABLE2_WIDE[`matrixrow',6]) " " ///
            (char(92) + char(92)) _n
    }

    if `panel' < 3 {
        file write table2tex "\midrule" _n
    }
}

file write table2tex "\bottomrule" _n
file write table2tex "\end{tabular}" _n
file close table2tex

log close table2
