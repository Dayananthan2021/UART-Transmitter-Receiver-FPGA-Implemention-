#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
for top in tb_uart_rx tb_two_boards; do
    mkdir -p "build/$top"
    "${VERILATOR:-verilator}" --binary --timing -j 2 --top-module "$top" \
        --Mdir "build/$top" rtl/*.v "tb/$top.sv"
    "build/$top/V$top"
done
