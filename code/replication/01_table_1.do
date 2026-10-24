/*******************************************************************************
01_table1.do

Purpose: Presents the estimates of beta from regression (40) of the paper for 
different clustering levels as well as t-statistics and P-values. 

I start from the replication package, which replicates all the CV3 results. 
*******************************************************************************/

ssc install summclust
ssc install boottest 
ssc install waldtest

* ------------------------------------------------------------
* Load the authors' hours dataset
* ------------------------------------------------------------

insheet using "$CSV_HOURS", clear


* ------------------------------------------------------------
* Hours: OLS with HC1 standard errors
* ------------------------------------------------------------

regress hours2 mw $REP_CONTROLS, vce(robust)

display as text "Estimation sample: " e(N)
display as text "Minimum-wage coefficient: " %9.4f _b[mw]
display as text "HC1 t-statistic: " ///
    %9.4f (_b[mw] / _se[mw])

display as text "HC1 normal-reference p-value: " ///
    %9.4f (2 * normal(-abs(_b[mw] / _se[mw])))

* ------------------------------------------------------------
* Hours: state-year clustering, CV1 and CV3
* ------------------------------------------------------------

summclust hours2 mw $REP_XVARS, ///
    fevar($REP_FEVARS) ///
    cluster(styear) rho(0.5) jack nograph

* Inspect the results matrix used by the authors.
mata: cvstuff

log close table1
