# AMBA AXI4-Lite UART & SPI Master SoC Peripheral Bridge

A synthesizable **AMBA AXI4-Lite Slave Peripheral Subsystem** in Verilog HDL bridging a RISC-V / MicroBlaze processor bus to memory-mapped **UART TX** and **SPI Master (Mode 0)** controllers, optimized for **Xilinx Vivado (Artix-7 / Spartan-7)** FPGA SoC prototyping.

## 1. SoC Bus & Peripheral Architecture
    [ RISC-V / MicroBlaze CPU ]
                 |
         (AMBA AXI4-Lite)
                 v
    +---------------------------+

    |  AXI4-Lite Slave Decoder  |  0x00: CTRL  | 0x04: STATUS
    |  (AW/W/B & AR/R Handshake)|  0x08: UART  | 0x0C: SPI
    +-------------+-------------+
                  |
         +--------+--------+
         v                 v
    [ UART TX ]      [ SPI Master ]
     (uart_tx)    (sclk, mosi, cs_n)

## 2. Register Map Specification
* **0x00 (CTRL_REG, W):** Bit 0 triggers UART transmission; Bit 1 triggers SPI transfer.
* **0x04 (STATUS_REG, R):** Bit 0 = uart_busy; Bit 1 = spi_busy.
* **0x08 (UART_DATA, R/W):** 8-bit TX payload register.
* **0x0C (SPI_DATA, R/W):** 8-bit MOSI payload register.

## 3. Artix-7 FPGA Resource Footprint
![Artix-7 FPGA Utilization](docs/fpga_utilization.png)

## 4. Simulation & Verification
    iverilog -o axi_sim.vvp rtl/axi4_lite_periph_bridge.v tb/tb_axi4_bridge.v
    vvp axi_sim.vvp
