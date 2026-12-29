#!/usr/bin/env bash
set -euo pipefail
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_pe rtl/compute/atlas_pe.sv
