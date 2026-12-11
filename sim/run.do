# From the repository root: vsim -c -do sim/run.do
onerror {quit -code 1}
onbreak {quit -code 1}
if {![file isdirectory work]} {vlib work}
vlog rtl/uart_tx.v rtl/uart_rx.v rtl/de0_uart.v
vlog -sv tb/tb_uart_rx.sv tb/tb_two_boards.sv
foreach {top duration} {tb_uart_rx 26ms tb_two_boards 400us} {
    vsim -voptargs=+acc work.$top +batch_check
    run $duration
    if {[examine -radix unsigned sim:/$top/passed] != 1} {quit -code 1}
    quit -sim
}
quit -code 0
