# Presentation formatting only: read existing exports before each LaTeX pass.
# This never runs Stata or changes the empirical outputs.
$pdflatex = 'python3 refresh_result_stars.py && ' . $pdflatex;
