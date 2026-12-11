# Full-duplex UART between two DE0-Nano FPGAs

Two original Terasic DE0-Nano boards run the same Verilog design. On either board, set four DIP switches and press KEY1 to send a byte. The other board displays the received byte on its eight LEDs. Both boards can send at the same time. Each uses its own 50 MHz oscillator.

## Board connections

Target device: Cyclone IV E EP4CE22F17C6. Check the board label before wiring. The DE0-Nano-SoC uses a different FPGA and pinout. Power down both boards, locate the JP1 pin-1 marking using Figure 3-9 of the manual, and make these three connections. Power each board separately. Leave the JP1 supply pins disconnected.

| Board A, GPIO-0 (JP1) | Board B, GPIO-0 (JP1) | Purpose |
|---|---|---|
| Pin 2, GPIO_0[0], FPGA D3 | Pin 4, GPIO_0[1], FPGA C3 | A TX → B RX |
| Pin 4, GPIO_0[1], FPGA C3 | Pin 2, GPIO_0[0], FPGA D3 | B TX → A RX |
| Pin 12, GND | Pin 12, GND | Common signal reference |

Use short jumper wires and 3.3 V logic levels. A PC RS-232 port uses incompatible electrical levels. Pin references: [Terasic manual, Figures 3-8 and 3-9 and Table 3-6](https://tams.informatik.uni-hamburg.de/lectures/2022ws/projekt/mikrorechner/doc/DE0-UserManual.pdf#page=18) and [reference design pin table](https://www.physics.wisc.edu/courses/home/spring2025/623/Altera-DEO_reference/Demonstration/DE0_NANO_ADC/DE0_NANO.htm).

## Build and program

1. Install Quartus Prime Lite or Quartus II with Cyclone IV E device support and the USB-Blaster driver. Extract or clone the whole repository so the relative RTL paths resolve.
2. Open **quartus/de0_uart.qpf**. Confirm the device is **EP4CE22F17C6** and top-level entity is **de0_uart**. Choose **Processing → Start Compilation**. Alternatively, from the quartus directory run `quartus_sh --flow compile de0_uart`.
3. Review the Fitter pin-out against the wiring table and confirm the 50 MHz clock meets setup and hold timing in TimeQuest.
4. Connect Board A over USB. In **Tools → Programmer**, select its USB-Blaster and JTAG mode. Add **quartus/output_files/de0_uart.sof** if needed, select **Program/Configure**, and click **Start**. Repeat for Board B with the same SOF. A JTAG SOF must be reloaded after a power cycle.
5. With both boards running, press and release **KEY0** on each. Both LED banks should clear. Set switches before pressing KEY1, then release KEY1 before the next transfer.

| Action | Expected result |
|---|---|
| A sets SW[3:0] = 0101 and presses KEY1 | B displays 1010 0101 (0xA5) on LED[7:0] |
| B sets SW[3:0] = 1010 and presses KEY1 | A displays 1010 1010 (0xAA) |
| Both press KEY1 with different switch settings | Each displays its peer's byte |
| Hold KEY1 while changing switches | One transmission per press; LEDs update on the next valid received byte |

The high nibble 0xA makes a valid transfer visible even when all switches are zero. LED0 is the least significant bit. For a scope capture, reference the probe to JP1 GND, probe JP1 pin 2, and trigger on a falling edge. Expect idle high, a bit period of 8.68 µs, and about 95.5 µs for one 11-bit frame. Set a serial decoder to **115200, 8E1, LSB first**.

## RTL and interface

| File | Function |
|---|---|
| rtl/uart_tx.v | Accepts data[7:0] on a rising clock edge when send is high and busy is low. Shifts out start (0), D0 through D7, even parity, then stop (1). Requests made while busy are ignored. |
| rtl/uart_rx.v | Synchronizes RX with two registers, verifies the start bit halfway through, then samples once at each bit center. A valid frame updates data and pulses valid. parity_error and frame_error pulse for one clock at the stop-bit decision. An invalid frame preserves the previous byte. |
| rtl/de0_uart.v | Synchronizes reset release, the board's hardware-debounced KEY1, and the switches. Connects both UARTs and the LEDs. |
| quartus/ | Project, device and I/O pin assignments, and 20 ns clock constraint. |
| tb/ and sim/ | Two self-checking SystemVerilog benches and simulator launch scripts. |
| docs/cv-entry.tex | LaTeX CV entry using the supplied repository URL. |

At 50 MHz, rounding 50,000,000 / 115,200 gives **434 clocks per bit** (115,207 baud, +0.0064%). To change baud, set the board top's CLKS_PER_BIT default to round(clock frequency / desired baud) and rebuild both boards. Use at least 16 clocks per bit to leave margin for synchronization and sampling. The core handles all eight data bits. Only the board demo fixes the upper four. There is no FIFO or flow control.

## Run the simulations

Start in the repository root. In a ModelSim or Questa command shell with vsim on PATH:

```sh
vsim -c -do sim/run.do
```

For interactive waveforms, after the batch run open the simulator GUI in the same directory and enter:

```tcl
vsim -voptargs=+acc work.tb_two_boards
add wave sim:/tb_two_boards/ab sim:/tb_two_boards/ba
add wave -radix hex sim:/tb_two_boards/led_a sim:/tb_two_boards/led_b
run -all
```

On Linux or WSL with Verilator 5, Bash, Make and a C++ compiler:

```sh
bash sim/run_verilator.sh
```

| Bench | What it checks |
|---|---|
| tb_uart_rx | Independent serial driver, short false start, all 256 byte values in contiguous frames, corrupted parity, missing stop, sustained low line and recovery. |
| tb_two_boards | Two complete board tops with 20.0 ns and 20.2 ns clocks, simultaneous different payloads, independent TX bit-order/parity check, held send key and a second press. |

Both benches passed in Verilator. Quartus fitting/timing, execution in ModelSim and physical-board or oscilloscope measurements are pending. To publish on GitHub, put the extracted repository contents at the repository root, including .gitignore. Generated compilation and simulator directories are excluded.
