<#
.SYNOPSIS
    Automated Local Compliance & Quality Scanner for IaC Guardrails.
.DESCRIPTION
    Runs:
    1. Terraform Format (fmt) check
    2. Terraform Validation across all modules and dev harness
    3. TFLint recursive scan
    4. Checkov Policy-as-Code Static Analysis
    Produces an evaluation table suitable for screenshot capture and dissertation logging.
#>

$ErrorActionPreference = "Continue"

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  IaC Security Guardrails - Automated Local Quality & Security Scanner " -ForegroundColor Cyan
Write-Host "  Dissertation Project: Phase 2 Evaluation" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

$startTime = Get-Date

# 1. Terraform Format Check
Write-Host "[Gate 1/4] Checking Terraform Formatting (terraform fmt -check)..." -ForegroundColor Yellow
$fmtOutput = terraform fmt -check -recursive 2>&1
$fmtExit = $LASTEXITCODE

if ($fmtExit -eq 0) {
    Write-Host " [PASS] All Terraform files are properly formatted." -ForegroundColor Green
} else {
    Write-Host " [FAIL] Unformatted files detected:" -ForegroundColor Red
    Write-Host $fmtOutput
}

# 2. Terraform Validation in environments/dev
Write-Host ""
Write-Host "[Gate 2/4] Validating Terraform Syntactic & Type Correctness..." -ForegroundColor Yellow
Push-Location "environments\dev"
$valOutput = terraform validate 2>&1
$valExit = $LASTEXITCODE
Pop-Location

if ($valExit -eq 0) {
    Write-Host " [PASS] Terraform validation passed successfully." -ForegroundColor Green
} else {
    Write-Host " [FAIL] Terraform validation encountered errors:" -ForegroundColor Red
    Write-Host $valOutput
}

# 3. TFLint Scan
Write-Host ""
Write-Host "[Gate 3/4] Running TFLint Across All Modules..." -ForegroundColor Yellow
$tflintOutput = tflint --recursive 2>&1
$tflintExit = $LASTEXITCODE

if ($tflintExit -eq 0) {
    Write-Host " [PASS] TFLint passed with 0 issues." -ForegroundColor Green
} else {
    Write-Host " [FAIL] TFLint flagged issues:" -ForegroundColor Red
    Write-Host $tflintOutput
}

# 4. Checkov Scan
Write-Host ""
Write-Host "[Gate 4/4] Running Checkov Policy-as-Code Scan on modules/..." -ForegroundColor Yellow
$checkovCmd = 'import sys; from checkov.main import Checkov; sys.exit(Checkov().run())'
$checkovOutput = python -c "$checkovCmd" --skip-download -d modules --framework terraform --quiet --compact 2>&1
$checkovExit = $LASTEXITCODE

Write-Host $checkovOutput
if ($checkovExit -eq 0) {
    Write-Host " [PASS] Checkov passed: 0 failed security checks." -ForegroundColor Green
} else {
    Write-Host " [FAIL] Checkov detected compliance violations." -ForegroundColor Red
}

$endTime = Get-Date
$duration = [math]::Round(($endTime - $startTime).TotalSeconds, 2)

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "                      EVALUATION SUMMARY                         " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Execution Time: $duration seconds"
Write-Host " Gate 1 (terraform fmt): $(if ($fmtExit -eq 0) { 'PASSED [OK]' } else { 'FAILED [X]' })"
Write-Host " Gate 2 (terraform val): $(if ($valExit -eq 0) { 'PASSED [OK]' } else { 'FAILED [X]' })"
Write-Host " Gate 3 (TFLint):        $(if ($tflintExit -eq 0) { 'PASSED [OK]' } else { 'FAILED [X]' })"
Write-Host " Gate 4 (Checkov SAST):  $(if ($checkovExit -eq 0) { 'PASSED [OK]' } else { 'FAILED [X]' })"
Write-Host "=================================================================" -ForegroundColor Cyan
