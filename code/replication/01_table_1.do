/*******************************************************************************
01_table1.do

Purpose: Presents the estimates of beta from regression (40) of the paper for 
different clustering levels as well as t-statistics and P-values. 

I start from the replication package, which replicates all the CV3 results. 
*******************************************************************************/

capture log close table1
log using "$LOGS/table_1.log", name(table1) text replace

*ssc install summclust
*ssc install boottest 

* ------------------------------------------------------------
* Load the authors' hours dataset
* ------------------------------------------------------------

insheet using "$CSV_HOURS", clear

* Results matrix: 24 rows and one column.
matrix HOURS = J(24, 1, .)
matrix colnames HOURS = Hours

matrix rownames HOURS = ///
    beta HC1_t HC1_p ///
    StateYear_CV1_t StateYear_CV1_p StateYear_WCR_p ///
    StateYear_CV3_t StateYear_CV3_p ///
    State_CV1_t State_CV1_p State_WCR_p ///
    State_CV3_t State_CV3_p ///
    Region_CV1_t Region_CV1_p Region_WCR_p ///
    Region_CV3_t Region_CV3_p ///
    State_Year_CV1_t State_Year_CV1_p State_Year_WCR_p ///
    Region_Year_CV1_t Region_Year_CV1_p Region_Year_WCR_p

* ------------------------------------------------------------
* 1. Coefficient and HC1 inference
* ------------------------------------------------------------

quietly regress hours2 mw $REP_CONTROLS, vce(robust)

display as text "Hours estimation sample: " e(N)

matrix HOURS[1,1] = _b[mw]
matrix HOURS[2,1] = _b[mw] / _se[mw]
matrix HOURS[3,1] = 2 * normal(-abs(_b[mw] / _se[mw]))

* ------------------------------------------------------------
* 2. State-year clustering: CV1 and CV3
* ------------------------------------------------------------

summclust hours2 mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(styear) nograph

matrix HOURS[4,1] = cvstuff[1,3]
matrix HOURS[5,1] = cvstuff[1,4]
matrix HOURS[7,1] = cvstuff[2,3]
matrix HOURS[8,1] = cvstuff[2,4]
* ------------------------------------------------------------
* 3. State clustering: CV1 and CV3
* ------------------------------------------------------------

summclust hours2 mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(statefip) nograph

matrix HOURS[9,1]  = cvstuff[1,3]
matrix HOURS[10,1] = cvstuff[1,4]
matrix HOURS[12,1] = cvstuff[2,3]
matrix HOURS[13,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 4. Region clustering: CV1 and CV3
* ------------------------------------------------------------

summclust hours2 mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(region) nograph

matrix HOURS[14,1] = cvstuff[1,3]
matrix HOURS[15,1] = cvstuff[1,4]
matrix HOURS[17,1] = cvstuff[2,3]
matrix HOURS[18,1] = cvstuff[2,4]
* ------------------------------------------------------------
* 5. One-way WCR bootstrap p-values
* ------------------------------------------------------------

* Refit because summclust runs auxiliary regressions internally.
* The following tests must use the original hours regression.
quietly regress hours2 mw $REP_CONTROLS, vce(robust)

* State-year: Rademacher weights.
boottest mw = 0, cluster(styear) ///
    weight(rademacher) reps($REP_B) noci

matrix HOURS[6,1] = r(p)

* State: Rademacher weights.
boottest mw = 0, cluster(statefip) ///
    weight(rademacher) reps($REP_B) noci

matrix HOURS[11,1] = r(p)

* Region: Webb weights.
boottest mw = 0, cluster(region) ///
    weight(webb) reps($REP_B) noci

matrix HOURS[16,1] = r(p)

* ------------------------------------------------------------
* 6. Two-way state and year clustering
* ------------------------------------------------------------

* CV1 statistic and analytical p-value.
waldtest mw = 0, cluster(statefip year) noci

matrix HOURS[19,1] = r(t)
matrix HOURS[20,1] = r(p)

* WCR: bootstrap by year using Rademacher weights.
* With 15 years, boottest enumerates the possible combinations.
boottest mw = 0, cluster(statefip year) bootcluster(year) ///
    weight(rademacher) reps($REP_B) noci

matrix HOURS[21,1] = r(p)

display as text "Year-bootstrap replications used: " r(reps)

* ------------------------------------------------------------
* 7. Two-way region and year clustering
* ------------------------------------------------------------

* CV1 statistic and analytical p-value.
waldtest mw = 0, cluster(region year) noci

matrix HOURS[22,1] = r(t)
matrix HOURS[23,1] = r(p)

* WCR: bootstrap by region using Webb weights.
boottest mw = 0, cluster(region year) bootcluster(region) ///
    weight(webb) reps($REP_B) noci

matrix HOURS[24,1] = r(p)

* ============================================================
* COLUMN 2: EMPLOYED
* Same specification and inference methods; outcome = empop.
* Continue the bootstrap random-number stream from the Hours block.
* Run the complete script through the master for reproducibility.
* ============================================================

insheet using "$CSV_EMPOP", clear

matrix EMPLOYED = J(24, 1, .)
matrix colnames EMPLOYED = Employed

* Use exactly the same row names and order as the Hours column.
local table1_rows : rownames HOURS
matrix rownames EMPLOYED = `table1_rows'

* ------------------------------------------------------------
* 1. Coefficient and HC1 inference
* ------------------------------------------------------------

quietly regress empop mw $REP_CONTROLS, vce(robust)

display as text "Employed estimation sample: " e(N)

matrix EMPLOYED[1,1] = _b[mw]
matrix EMPLOYED[2,1] = _b[mw] / _se[mw]
matrix EMPLOYED[3,1] = 2 * normal(-abs(_b[mw] / _se[mw]))

* ------------------------------------------------------------
* 2. State-year clustering: CV1 and CV3
* ------------------------------------------------------------

summclust empop mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(styear) nograph

matrix EMPLOYED[4,1] = cvstuff[1,3]
matrix EMPLOYED[5,1] = cvstuff[1,4]
matrix EMPLOYED[7,1] = cvstuff[2,3]
matrix EMPLOYED[8,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 3. State clustering: CV1 and CV3
* ------------------------------------------------------------

summclust empop mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(statefip) nograph

matrix EMPLOYED[9,1]  = cvstuff[1,3]
matrix EMPLOYED[10,1] = cvstuff[1,4]
matrix EMPLOYED[12,1] = cvstuff[2,3]
matrix EMPLOYED[13,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 4. Region clustering: CV1 and CV3
* ------------------------------------------------------------

summclust empop mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(region) nograph

matrix EMPLOYED[14,1] = cvstuff[1,3]
matrix EMPLOYED[15,1] = cvstuff[1,4]
matrix EMPLOYED[17,1] = cvstuff[2,3]
matrix EMPLOYED[18,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 5. One-way WCR bootstrap p-values
* ------------------------------------------------------------

* Refit the original model after summclust's auxiliary regressions.
quietly regress empop mw $REP_CONTROLS, vce(robust)

boottest mw = 0, cluster(styear) ///
    weight(rademacher) reps($REP_B) noci
matrix EMPLOYED[6,1] = r(p)

boottest mw = 0, cluster(statefip) ///
    weight(rademacher) reps($REP_B) noci
matrix EMPLOYED[11,1] = r(p)

boottest mw = 0, cluster(region) ///
    weight(webb) reps($REP_B) noci
matrix EMPLOYED[16,1] = r(p)

* ------------------------------------------------------------
* 6. Two-way state and year clustering
* ------------------------------------------------------------

waldtest mw = 0, cluster(statefip year) noci
matrix EMPLOYED[19,1] = r(t)
matrix EMPLOYED[20,1] = r(p)

boottest mw = 0, cluster(statefip year) bootcluster(year) ///
    weight(rademacher) reps($REP_B) noci
matrix EMPLOYED[21,1] = r(p)

* ------------------------------------------------------------
* 7. Two-way region and year clustering
* ------------------------------------------------------------

waldtest mw = 0, cluster(region year) noci
matrix EMPLOYED[22,1] = r(t)
matrix EMPLOYED[23,1] = r(p)

boottest mw = 0, cluster(region year) bootcluster(region) ///
    weight(webb) reps($REP_B) noci
matrix EMPLOYED[24,1] = r(p)

* ============================================================
* COLUMN 3: STUDENT
* Same specification and inference methods; outcome = student.
* Continue the bootstrap random-number stream from the preceding columns.
* Run the complete script through the master for reproducibility.
* ============================================================

insheet using "$CSV_EMPOP", clear

matrix STUDENT = J(24, 1, .)
matrix colnames STUDENT = Student

* Use exactly the same row names and order as the preceding columns.
local table1_rows : rownames HOURS
matrix rownames STUDENT = `table1_rows'

* ------------------------------------------------------------
* 1. Coefficient and HC1 inference
* ------------------------------------------------------------

quietly regress student mw $REP_CONTROLS, vce(robust)

display as text "Student estimation sample: " e(N)

matrix STUDENT[1,1] = _b[mw]
matrix STUDENT[2,1] = _b[mw] / _se[mw]
matrix STUDENT[3,1] = 2 * normal(-abs(_b[mw] / _se[mw]))

* ------------------------------------------------------------
* 2. State-year clustering: CV1 and CV3
* ------------------------------------------------------------

summclust student mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(styear) nograph

matrix STUDENT[4,1] = cvstuff[1,3]
matrix STUDENT[5,1] = cvstuff[1,4]
matrix STUDENT[7,1] = cvstuff[2,3]
matrix STUDENT[8,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 3. State clustering: CV1 and CV3
* ------------------------------------------------------------

summclust student mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(statefip) nograph

matrix STUDENT[9,1]  = cvstuff[1,3]
matrix STUDENT[10,1] = cvstuff[1,4]
matrix STUDENT[12,1] = cvstuff[2,3]
matrix STUDENT[13,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 4. Region clustering: CV1 and CV3
* ------------------------------------------------------------

summclust student mw $REP_XVARS, ///
    fevar($REP_FEVARS) cluster(region) nograph

matrix STUDENT[14,1] = cvstuff[1,3]
matrix STUDENT[15,1] = cvstuff[1,4]
matrix STUDENT[17,1] = cvstuff[2,3]
matrix STUDENT[18,1] = cvstuff[2,4]

* ------------------------------------------------------------
* 5. One-way WCR bootstrap p-values
* ------------------------------------------------------------

* Refit the original model after summclust's auxiliary regressions.
quietly regress student mw $REP_CONTROLS, vce(robust)

boottest mw = 0, cluster(styear) ///
    weight(rademacher) reps($REP_B) noci
matrix STUDENT[6,1] = r(p)

boottest mw = 0, cluster(statefip) ///
    weight(rademacher) reps($REP_B) noci
matrix STUDENT[11,1] = r(p)

boottest mw = 0, cluster(region) ///
    weight(webb) reps($REP_B) noci
matrix STUDENT[16,1] = r(p)

* ------------------------------------------------------------
* 6. Two-way state and year clustering
* ------------------------------------------------------------

waldtest mw = 0, cluster(statefip year) noci
matrix STUDENT[19,1] = r(t)
matrix STUDENT[20,1] = r(p)

boottest mw = 0, cluster(statefip year) bootcluster(year) ///
    weight(rademacher) reps($REP_B) noci
matrix STUDENT[21,1] = r(p)

* ------------------------------------------------------------
* 7. Two-way region and year clustering
* ------------------------------------------------------------

waldtest mw = 0, cluster(region year) noci
matrix STUDENT[22,1] = r(t)
matrix STUDENT[23,1] = r(p)

boottest mw = 0, cluster(region year) bootcluster(region) ///
    weight(webb) reps($REP_B) noci
matrix STUDENT[24,1] = r(p)

* Assemble the completed columns before the independently runnable export section.
matrix TABLE1 = (HOURS, EMPLOYED, STUDENT)

* ------------------------------------------------------------
* FINAL EXPORT: one Excel file and one LaTeX table
* This section can be rerun on its own while TABLE1 is in memory.
* ------------------------------------------------------------

matrix list TABLE1, format(%9.4f)

* Excel: keep the full numerical precision; display four decimals.
putexcel set "$TABLES/table_1.xlsx", replace
putexcel A1 = matrix(TABLE1), names nformat("0.0000")

* LaTeX: a tabular fragment included by output/paper/cluster_robust_replication.tex.
* Define display labels in the same order as the 24 rows of TABLE1.
local group_2 "None: HC\(_1\)"
local group_4 "State-year: CV\(_1\)"
local group_7 "State-year: CV\(_3\)"
local group_9 "State: CV\(_1\)"
local group_12 "State: CV\(_3\)"
local group_14 "Region: CV\(_1\)"
local group_17 "Region: CV\(_3\)"
local group_19 "State \& year: two-way CV\(_1\)"
local group_22 "Region \& year: two-way CV\(_1\)"

local label_1 "\(\widehat{\beta}\)"
local label_2 "\(t\)-statistic"
local label_3 "P value, \(N(0,1)\)"
local label_4 "\(t\)-statistic"
local label_5 "P value, \(t(764)\)"
local label_6 "P value, WCR"
local label_7 "\(t\)-statistic"
local label_8 "P value, \(t(764)\)"
local label_9 "\(t\)-statistic"
local label_10 "P value, \(t(50)\)"
local label_11 "P value, WCR"
local label_12 "\(t\)-statistic"
local label_13 "P value, \(t(50)\)"
local label_14 "\(t\)-statistic"
local label_15 "P value, \(t(8)\)"
local label_16 "P value, WCR"
local label_17 "\(t\)-statistic"
local label_18 "P value, \(t(8)\)"
local label_19 "\(t\)-statistic"
local label_20 "P value, \(t(14)\)"
local label_21 "P value, WCR (year)"
local label_22 "\(t\)-statistic"
local label_23 "P value, \(t(8)\)"
local label_24 "P value, WCR (region)"

capture file close table1tex
file open table1tex using "$TABLES/table_1.tex", write replace text

file write table1tex "% Generated by code/replication/01_table_1.do; edit the do-file to change this table." _n
file write table1tex "\begin{tabular}{@{}llrrr@{}}" _n
file write table1tex "\toprule" _n
file write table1tex "Clustering level & Statistic & Hours & Employed & Student " ///
    (char(92) + char(92)) _n
file write table1tex "\midrule" _n

forvalues row = 1/24 {
    if inlist(`row', 2, 4, 7, 9, 12, 14, 17, 19, 22) {
        file write table1tex "\addlinespace[0.35em]" _n
    }

    file write table1tex "`group_`row'' & `label_`row'' & " ///
        %9.4f (TABLE1[`row',1]) " & " ///
        %9.4f (TABLE1[`row',2]) " & " ///
        %9.4f (TABLE1[`row',3]) " " (char(92) + char(92)) _n
}

file write table1tex "\bottomrule" _n
file write table1tex "\end{tabular}" _n
file close table1tex

* Remove the obsolete partial Excel exports after the full exports succeed.
capture erase "$TABLES/table_1_hours.xlsx"
capture erase "$TABLES/table_1_hours_employed.xlsx"

log close table1
