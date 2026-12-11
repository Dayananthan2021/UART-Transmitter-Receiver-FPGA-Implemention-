create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]
derive_clock_uncertainty
# Inputs arrive independently of the board clock. The RTL synchronizes each
# before use. These port exceptions leave register-to-register paths timed.
set_false_path -from [get_ports {UART_RX KEY[*] SW[*]}]
# UART has no forwarded clock; LEDs are human-visible indicators.
set_false_path -to [get_ports {UART_TX LED[*]}]
