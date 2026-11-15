* ============================================================
* ECON 761 - Cluster-Robust Inference Replication
* MacKinnon, Nielsen, and Webb (2023)
*
* This master do-file:
*   1. Selects the collaborator's local project path.
*   2. Defines shared paths, regression controls, and bootstrap settings.
*   3. Runs the selected replication and extension scripts.
*
* Uncomment the do-file calls below to select which tables to run.
* Each table script loads its data, resets the seed, and opens its log.
* Tables, figures, and logs are saved in output/.
* The authors' scripts in code/original/ remain unchanged.
* ============================================================
version 16.0
clear all
set more off
capture log close
set linesize 120


if "`c(username)'" == "audreyruelgauthier" {
    global ROOT "/Users/audreyruelgauthier/Documents/Code/econ761-cluster-robust-replication"
}
else if "`c(username)'" == "maria" {
    global ROOT "/Users/maria/Documents/GitHub/econ761-cluster-robust-replication"
}

cd "$ROOT"

global ORIGINAL    "$ROOT/code/original"
global REPLICATION "$ROOT/code/replication"
global EXTENSIONS  "$ROOT/code/extensions"
global DATA        "$ROOT/data"
global OUTPUT      "$ROOT/output"
global TABLES      "$OUTPUT/tables"
global FIGURES     "$OUTPUT/figures"
global LOGS        "$OUTPUT/logs"
global PAPER       "$OUTPUT/paper"
global PRESENTATION "$OUTPUT/presentation"


global CSV_HOURS "$DATA/min_wage_teen_hours2.csv"
global CSV_EMPOP "$DATA/min_wage_teen_empop.csv"

capture mkdir "$OUTPUT"
capture mkdir "$TABLES"
capture mkdir "$FIGURES"
capture mkdir "$LOGS"
capture mkdir "$PRESENTATION"

* Shared specification and published replication settings. // Need to confirm below - this was recommended by chatgpt for replication 
global REP_CONTROLS "black female i.educ i.age i.year i.state"
global REP_XVARS    "black female"
global REP_FEVARS   "educ age year state"
global REP_SEED     98789
global REP_B        99999

set rng mt64
set seed $REP_SEED

* ============================================================
* Replication
* Uncomment each call once its script is implemented
* ============================================================

*do "$REPLICATION/01_table_1.do"
*do "$REPLICATION/02_table_2.do"
*do "$REPLICATION/03_table_3.do"

* ============================================================
* Extensions
* Extension tables use their own numbering so additional replication
* tables can be added without renaming the extension files.
* ============================================================

*do "$EXTENSIONS/01_extension_table_1.do"
*do "$EXTENSIONS/02_extension_table_2.do"
