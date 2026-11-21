#!/usr/bin/env bash
set -eo pipefail

echo "================================================================="
echo "  IaC Security Guardrails - Automated Local Quality & Security Scanner "
echo "  Dissertation Project: Phase 2 Evaluation"
echo "================================================================="
echo ""

START_TIME=$(date +%s)

echo "[Gate 1/4] Checking Terraform Formatting..."
terraform fmt -check -recursive
echo " [PASS] Formatting valid."

echo ""
echo "[Gate 2/4] Validating Terraform Code..."
(cd environments/dev && terraform validate)
echo " [PASS] Validation succeeded."

echo ""
echo "[Gate 3/4] Running TFLint..."
tflint --recursive
echo " [PASS] TFLint completed with 0 errors."

echo ""
echo "[Gate 4/4] Running Checkov Policy-as-Code SAST..."
python -c "import sys; from checkov.main import Checkov; sys.exit(Checkov().run())" --skip-download -d modules --framework terraform --quiet --compact
echo " [PASS] Checkov completed with 0 failed checks."

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo ""
echo "================================================================="
echo "                      EVALUATION SUMMARY                         "
echo "================================================================="
echo " Total Duration: ${DURATION}s"
echo " All 4 Quality and Security Gates Passed Successfully."
echo "================================================================="
