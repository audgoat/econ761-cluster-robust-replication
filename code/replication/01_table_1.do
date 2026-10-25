/*******************************************************************************
01_table1.do

Purpose: Presents the estimates of beta from regression (40) of the paper for 
different clustering levels as well as t-statistics and P-values. 

I start from the replication package, which replicates all the CV3 results. 
*******************************************************************************/

capture log close table1
log using "$LOGS/table_1.log", name(table1) text replace

ssc install summclust
ssc install boottest 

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

* ------------------------------------------------------------
* 8. Display and export the complete Hours column
* ------------------------------------------------------------

matrix list HOURS, format(%9.4f)

putexcel set "$TABLES/table_1_hours.xlsx", replace
putexcel A1 = matrix(HOURS), names nformat("0.0000")

log close table1
