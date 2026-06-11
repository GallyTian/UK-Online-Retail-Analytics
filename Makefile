# UK Online Retail Analytics — Makefile
# ============================================================================
# Usage:
#   make              Render both CN + EN reports
#   make analysis     Run full pipeline R script (analysis.R)
#   make en           English version only
#   make cn           Chinese version only
#   make clean        Remove rendered outputs
#   make clean_all    Remove all outputs + processed data
# ============================================================================

RSCRIPT := Rscript
SCRIPT  := run.R

.PHONY: all analysis en cn clean clean_all

all:
	$(RSCRIPT) $(SCRIPT) all

analysis:
	$(RSCRIPT) analysis.R

en:
	$(RSCRIPT) $(SCRIPT) en

cn:
	$(RSCRIPT) $(SCRIPT) cn

clean:
	rm -f reports/output/*.html

clean_all:
	rm -f  reports/output/*.html
	rm -f  data/processed/*.csv
	rm -rf output/figures/*
	rm -rf output/tables/*
