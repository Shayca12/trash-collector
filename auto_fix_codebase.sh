#!/bin/bash

# Auto-Fix Codebase Script
# 
# This script orchestrates multiple linters and formatters to sanitize the codebase.
# It targets:
#   - Python (.py): black, isort, autopep8
#   - YAML/Kubernetes (.yaml, .yml): prettier
#   - Bash (.sh): shfmt
#   - Spelling (all files): codespell
#
# USAGE:
#   ./auto_fix_codebase.sh [--dry-run]
#
# DISCLAIMER:
#   This script fixes syntax, formatting, and spelling errors.
#   It DOES NOT fix logical errors or business logic bugs.
#   Always review changes (git diff) before committing!

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

DRY_RUN=false
if [[ "$1" == "--dry-run" ]]; then
    DRY_RUN=true
fi

log_info() { echo -e "${GREEN}[INFO] $1${NC}"; }
log_warn() { echo -e "${YELLOW}[WARN] $1${NC}"; }
log_error() { echo -e "${RED}[ERROR] $1${NC}"; }
log_step() { echo -e "${BLUE}[STEP] $1${NC}"; }

# Check dependencies
check_dependencies() {
    log_step "Checking dependencies..."
    
    MISSING_PY_TOOLS=false
    
    # Check Python
    if ! command -v python3 &> /dev/null; then
        log_error "Python3 is not installed."
        exit 1
    fi

    # We will try to use a local venv for python tools if they aren't globally installed
    # forcing install to temporary venv to ensure we have them
    log_info "Setting up temporary virtual environment for tools..."
    if [ -d ".fix_venv" ]; then
        source .fix_venv/bin/activate
    else
        python3 -m venv .fix_venv
        source .fix_venv/bin/activate || source .fix_venv/Scripts/activate
    fi

    log_info "Installing/Verifying Python tools (black, isort, autopep8, codespell)..."
    pip install --quiet black isort autopep8 codespell

    # Check Node/Prettier
    if ! command -v npx &> /dev/null; then
        log_warn "npx (Node.js) is not found. YAML formatting will be skipped."
        HAS_NODE=false
    else
        HAS_NODE=true
    fi

    # Check shfmt
    if ! command -v shfmt &> /dev/null; then
        log_warn "shfmt is not found. Bash scripts will not be formatted."
        log_warn "To install shfmt: 'go install mvdan.cc/sh/v3/cmd/shfmt@latest' or install via package manager."
        HAS_SHFMT=false
    else
        HAS_SHFMT=true
    fi
}

fix_python() {
    log_step "Processing Python files..."
    
    if [ "$DRY_RUN" = true ]; then
        log_info "Running isort (Dry Run)..."
        isort . --check-only --diff
        log_info "Running black (Dry Run)..."
        black . --check --diff
        log_info "Running autopep8 (Dry Run)..."
        autopep8 --diff --recursive .
    else
        log_info "Sorting imports with isort..."
        isort .
        log_info "Formatting with black..."
        black .
        log_info "Fixing PEP-8 issues with autopep8..."
        autopep8 --in-place --recursive .
    fi
}

fix_yaml() {
    if [ "$HAS_NODE" = false ]; then return; fi
    log_step "Processing YAML files..."

    if [ "$DRY_RUN" = true ]; then
        log_info "Checking YAML with Prettier..."
        npx prettier "**/*.{yaml,yml}" --check
    else
        log_info "Formatting YAML with Prettier..."
        npx prettier "**/*.{yaml,yml}" --write
    fi
}

fix_bash() {
    if [ "$HAS_SHFMT" = false ]; then return; fi
    log_step "Processing Bash scripts..."
    
    # Find shell files
    FILES=$(find . -name "*.sh" -not -path "*/.fix_venv/*")
    
    if [ -z "$FILES" ]; then
        log_info "No bash files found."
        return
    fi
    
    if [ "$DRY_RUN" = true ]; then
        log_info "Checking Bash files with shfmt..."
        shfmt -d -i 2 -ci $FILES
    else
        log_info "Formatting Bash files with shfmt..."
        shfmt -w -i 2 -ci $FILES
    fi
}

fix_spelling() {
    log_step "Checking Spelling (codespell)..."
    # Ignore the venv directory and .git
    
    if [ "$DRY_RUN" = true ]; then
        codespell --skip="./.fix_venv,./.git,*.lock" 
    else
        # Write changes implies fixing found typos automatically
        codespell --write-changes --skip="./.fix_venv,./.git,*.lock"
    fi
}

# MAIN EXECUTION
if [ "$DRY_RUN" = true ]; then
    log_info "STARTING DRY RUN - NO FILES WILL BE CHANGED"
else
    log_info "STARTING AUTO-FIX - FILES WILL BE MODIFIED"
    log_warn "Make sure you have committed your current work before proceeding!"
    # Optional: read -p "Press [Enter] to continue..."
fi

check_dependencies

fix_python
fix_yaml
fix_bash
fix_spelling

log_step "Cleanup..."
# Optionally remove venv, but keeping it makes subsequent runs faster.
# rm -rf .fix_venv 

echo ""
if [ "$DRY_RUN" = true ]; then
    log_info "Dry Run Complete. Review output above."
else
    log_info "Auto-Fix Complete! Codebase should be sanitized."
    log_warn "Please run tests (e.g., verify_deployment.sh) to ensure no logical changes occurred."
fi
