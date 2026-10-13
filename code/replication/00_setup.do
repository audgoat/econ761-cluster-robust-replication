/*
ECON 761 - MacKinnon, Nielsen, and Webb replication
Run from the repository root.

Audrey:
    cd "/Users/audreyruelgauthier/Documents/Code/econ761-cluster-robust-replication"
Partner:
    cd "/PATH/TO/econ761-cluster-robust-replication"

Then:
    do "code/replication/00_setup.do"
*/

version 16.0
set more off
set linesize 120

* Portable paths: the current working directory must be the repo root.
global ROOT "`c(pwd)'"

capture confirm file "$ROOT/code/replication/00_setup.do"
if _rc {
    display as error "Run this file with Stata's working directory set to the repository root."
    exit 601
}

global ORIGINAL    "$ROOT/code/original"
global REPLICATION "$ROOT/code/replication"
global DATA        "$ROOT/data"
global OUTPUT      "$ROOT/output"
global TABLES      "$OUTPUT/tables"
global FIGURES     "$OUTPUT/figures"
global LOGS        "$OUTPUT/logs"

global CSV_HOURS "$DATA/min_wage_teen_hours2.csv"
global CSV_EMPOP "$DATA/min_wage_teen_empop.csv"

capture mkdir "$OUTPUT"
capture mkdir "$TABLES"
capture mkdir "$FIGURES"
capture mkdir "$LOGS"

* Shared specification and published replication settings.
global REP_CONTROLS "black female i.educ i.age i.year i.state"
global REP_XVARS    "black female"
global REP_FEVARS   "educ age year state"
global REP_SEED     98789
global REP_B        99999

set rng mt64
set seed $REP_SEED

* Environment diagnostic log.
capture log close setup
log using "$LOGS/00_setup.log", name(setup) text replace

display as text "Installed Stata version: " c(stata_version)
display as text "Command version in setup: " c(version)
display as text "Operating system: `c(os)'"
display as text "Run: `c(current_date)' `c(current_time)'"
display as text "Repository: $ROOT"
display as text "Data directory: $DATA"
display as text "RNG: mt64; seed: $REP_SEED; final bootstrap draws: $REP_B"

* Check availability; package compatibility is reviewed separately.
local missing_packages = 0
foreach cmd in summclust boottest waldtest {
    capture which `cmd'
    if _rc {
        display as error "Missing command: `cmd'"
        local missing_packages = `missing_packages' + 1
    }
    else {
        which `cmd'
    }
}

* Verify expected inputs without loading or changing them.
local missing_data = 0
foreach input in CSV_HOURS CSV_EMPOP {
    local input_path : global `input'
    capture confirm file "`input_path'"
    if _rc {
        display as error "Missing input: `input_path'"
        local missing_data = `missing_data' + 1
    }
    else {
        display as text "Found input: `input_path'"
    }
}

if (`missing_packages' > 0 | `missing_data' > 0) {
    display as error "Setup checks incomplete. Resolve the missing items listed above."
    log close setup
    exit 499
}

display as result "Setup checks passed. Review package versions before estimating tables."
log close setup
