# 🚀 APB4 Master–Slave Design and Verification using SystemVerilog

A complete APB4 master and register-slave implementation with a modular, class-based SystemVerilog verification environment.

## 📌 1. Project Overview

This project focuses on the RTL design and functional verification of an **AMBA APB4 (Advanced Peripheral Bus) master and register slave** using SystemVerilog.

The project includes a transaction-based, class-oriented verification environment developed without UVM. It demonstrates practical Design Verification concepts such as stimulus generation, driver-monitor architecture, self-checking scoreboarding, protocol assertions and functional coverage.

### Key Features

- APB4 master with a three-state FSM.
- APB4 slave with four 32-bit memory-mapped registers.
- Modular class-based SystemVerilog testbench.
- Directed and random transaction generation.
- Mailbox-based communication.
- Self-checking scoreboard with an independent reference model.
- APB protocol assertions.
- Functional coverage using hit counters.
- Byte-strobe verification.
- Wait-state insertion and verification.
- Protection and error-response checking.
- Random back-to-back transaction testing.

## 🧰 2. Tools and Technologies

| Category                      | Technology                                 |
| ----------------------------- | ------------------------------------------ |
| Hardware Description Language | SystemVerilog                              |
| Protocol                      | AMBA APB4                                  |
| Simulation                    | ModelSim Intel FPGA Starter Edition 2020.1 |
| Verification Methodology      | Class-based SystemVerilog (Non-UVM)        |
| Version Control               | Git and GitHub                             |

## 📖 3. Understanding APB4

The Advanced Peripheral Bus (APB) is part of the AMBA protocol family developed by Arm. It is designed for simple, low-bandwidth peripheral communication.

Typical APB-connected peripherals include UART, GPIO, timers, SPI and I2C controllers.

APB4 introduces byte write strobes (`PSTRB`) and protection attributes (`PPROT`).

### 3.1 APB4 Interface Signals

| Signal  | Width | Direction      | Description            |
| ------- | ----: | -------------- | ---------------------- |
| PCLK    |     1 | Input          | APB clock              |
| PRESETn |     1 | Input          | Active-low reset       |
| PSEL    |     1 | Master → Slave | Selects the peripheral |
| PENABLE |     1 | Master → Slave | Indicates ACCESS phase |
| PWRITE  |     1 | Master → Slave | 1 = Write, 0 = Read    |
| PADDR   |     8 | Master → Slave | Register address       |
| PWDATA  |    32 | Master → Slave | Write data             |
| PSTRB   |     4 | Master → Slave | Byte write strobes     |
| PPROT   |     3 | Master → Slave | Protection attributes  |
| PRDATA  |    32 | Slave → Master | Read data              |
| PREADY  |     1 | Slave → Master | Transfer completion    |
| PSLVERR |     1 | Slave → Master | Error response         |

### 3.2 APB Transfer Phases

An APB transfer consists of two main phases: SETUP and ACCESS.

| Phase             | PSEL | PENABLE | Description                                |
| ----------------- | ---: | ------: | ------------------------------------------ |
| IDLE              |    0 |       0 | No active transfer                         |
| SETUP             |    1 |       0 | Address and control are presented          |
| ACCESS - Waiting  |    1 |       1 | Slave inserts wait states using PREADY = 0 |
| ACCESS - Complete |    1 |       1 | Transfer completes when PREADY = 1         |

**Protocol sequence:**

1. The master asserts PSEL to select the slave.
2. The master asserts PENABLE during the ACCESS phase.
3. The slave can extend the ACCESS phase by keeping PREADY low.
4. The transfer completes on a rising clock edge when PSEL, PENABLE and PREADY are all high.
5. Address, control and write data remain stable until completion.

### 3.3 Protection Attributes (PPROT)

| Bit      | Attribute   | Description            |
| -------- | ----------- | ---------------------- |
| PPROT[0] | Privileged  | 1 = Privileged access  |
| PPROT[1] | Non-secure  | 1 = Non-secure access  |
| PPROT[2] | Instruction | 1 = Instruction access |

In this project, writes to register address `0x0C` require privileged access (`PPROT[0] = 1`).

## 🏗️ 4. RTL Design Architecture

The design consists of two primary hardware blocks.

### 4.1 APB4 Master

**File:** `RTL/apb4_master.sv`

The APB4 master controls communication with the slave using a three-state FSM:

`IDLE → SETUP → ACCESS`

**Responsibilities:**

- Accept commands using `cmd_valid` and `cmd_ready`.
- Generate APB address and control signals.
- Drive write data and byte strobes.
- Generate SETUP and ACCESS phases.
- Wait for the slave to assert PREADY.
- Capture PRDATA and PSLVERR.
- Generate responses using `rsp_done`, `rsp_rdata` and `rsp_err`.

The master also supports consecutive transactions according to its command-handshake implementation.

### 4.2 APB4 Register Slave

**File:** `RTL/apb4_slave.sv`

The slave implements four 32-bit memory-mapped registers.

| Address             | Register | Behaviour                              |
| ------------------- | -------- | -------------------------------------- |
| 0x00                | REG0     | Read/Write                             |
| 0x04                | REG1     | Read/Write                             |
| 0x08                | REG2     | Read/Write with two wait states        |
| 0x0C                | REG3     | Read/Write; privileged writes required |
| Other addresses     | —        | Error response                         |
| Unaligned addresses | —        | Error response                         |

**Slave functionality:**

- Four 32-bit registers.
- Synchronous active-low reset.
- Address decoding.
- Read and write operations.
- Byte-level write updates using PSTRB.
- Two wait states at address 0x08.
- Privileged-access checking.
- Error response for invalid and unaligned accesses.

The register map, wait states and protection policy are project-specific design choices, not mandatory APB4 requirements.

### 4.3 Byte-Strobe Operation

PSTRB contains one write-enable bit for each byte of the 32-bit write data.

| PSTRB | Byte Updated     |
| ----- | ---------------- |
| 0001  | PWDATA[7:0]      |
| 0010  | PWDATA[15:8]     |
| 0100  | PWDATA[23:16]    |
| 1000  | PWDATA[31:24]    |
| 1111  | All four bytes   |
| 0000  | No bytes updated |

**Example:**

- Previous register value: `32'h11223344`
- Write data: `32'hAABBCCDD`
- PSTRB: `4'b0011`
- Expected register value: `32'h1122CCDD`

Only the lower two bytes are updated.

## 🧪 5. Verification Environment Architecture

The design is verified using a modular, class-based SystemVerilog testbench without UVM.

### 5.1 Testbench Architecture

```text
                      TEST
                        |
                   ENVIRONMENT
                        |
             +----------+----------+
             |                     |
           AGENT               SCOREBOARD
             |               (Reference Model)
       +-----+-----+               ^
       |     |     |               |
      GEN  DRIVER MONITOR ---------+
             |
       Command Interface
             |
         APB4 MASTER
             |
          APB4 BUS
             |
         APB4 SLAVE

       ASSERTIONS monitor
          APB4 signals

       COVERAGE samples
       completed transfers
```

### 5.2 Verification Components

| Component   | File                | Responsibility                               |
| ----------- | ------------------- | -------------------------------------------- |
| Transaction | apb4_transaction.sv | Represents an APB transaction                |
| Generator   | apb4_generator.sv   | Creates directed and random transactions     |
| Driver      | apb4_driver.sv      | Sends commands to the master                 |
| Monitor     | apb4_monitor.sv     | Observes commands, bus signals and responses |
| Agent       | apb4_agent.sv       | Groups generator, driver and monitor         |
| Scoreboard  | apb4_scoreboard.sv  | Predicts and compares expected results       |
| Coverage    | apb4_coverage.sv    | Tracks verification scenarios                |
| Environment | apb4_environment.sv | Instantiates and connects components         |
| Test        | apb4_test.sv        | Controls test execution                      |
| Package     | apb4_pkg.sv         | Includes verification classes                |
| Assertions  | apb4_assertions.sv  | Checks protocol behavior                     |
| Interface   | apb4_if.sv          | Groups design and testbench signals          |
| Top         | top.sv              | Instantiates the DUT and testbench           |

### 5.3 Transaction Flow

1. Generator creates a transaction.
2. Driver receives the transaction.
3. Driver provides the command to the master.
4. Master performs the APB transfer.
5. Monitor observes the completed transfer.
6. Scoreboard checks actual and expected results.
7. Coverage records the observed scenario.

SystemVerilog mailboxes are used for communication between verification components.

The testbench drives signals on the falling clock edge and samples relevant signals on the rising edge to avoid simulation race conditions.

## ✅ 6. Self-Checking Scoreboard

**File:** `TB/apb4_scoreboard.sv`

The scoreboard maintains an independent reference model of the four registers.

For every transaction, it checks three aspects:

**1. Master Bus Verification**

- Correct address.
- Correct read/write operation.
- Correct write data.
- Correct byte strobes.
- Correct protection attributes.

**2. Slave Response Verification**

- Correct read data.
- Correct register update.
- Correct error response.
- Correct wait-state behavior.

**3. Master Response Verification**

- Correct response data.
- Correct error indication.
- Correct response completion.

For write operations, the reference model updates only the byte lanes enabled by PSTRB.

Rejected writes must not modify the expected register contents.

## 📋 7. Verification Test Plan

The regression includes directed scenarios followed by 500 random back-to-back transfers.

| No. | Test Scenario                   | Expected Result                  | Transfers |
| --: | ------------------------------- | -------------------------------- | --------: |
|   1 | Reset values                    | All registers read zero          |         4 |
|   2 | Write and read all registers    | Read data matches written data   |         8 |
|   3 | Byte-strobe verification        | Only selected bytes change       |         8 |
|   4 | Wait-state verification         | Two wait states at 0x08          |         2 |
|   5 | Protection verification         | Unprivileged write returns error |         2 |
|   6 | Invalid and unaligned addresses | PSLVERR asserted                 |         3 |
|   7 | Reset recovery                  | Registers clear and work again   |         3 |
|   8 | Random back-to-back transfers   | All checks pass                  |       500 |
|     | **Total**                       |                                  |   **530** |

### Directed Testing

Directed tests verify specific scenarios, including:

- Register reset values.
- Full-word write and read.
- Individual byte writes.
- Partial byte writes.
- Zero-strobe writes.
- Wait-state insertion.
- Protection violations.
- Invalid address accesses.

### Random Testing

Random testing explores combinations of:

- Address.
- Read/write operation.
- Write data.
- Byte strobes.
- Protection attributes.
- Consecutive transfers.

All generated transfers are checked using the self-checking scoreboard.

## 🔍 8. Protocol Assertions

**File:** `TB/apb4_assertions.sv`

Assertions are used to detect protocol violations.

The implemented assertion checks cover:

- PENABLE must not be high without PSEL.
- SETUP must be followed by ACCESS.
- Address and control signals must remain stable during transfers.
- Signals must remain stable during wait states.
- Completed transfers must generate the expected master response.
- PSLVERR must be interpreted during the completing ACCESS cycle.
- PSTRB must be zero during read transfers.

## 📊 9. Functional Coverage

**File:** `TB/apb4_coverage.sv`

Functional coverage tracks whether important verification scenarios have been exercised.

| Coverage Item        | Scenarios                                                       | Bins |
| -------------------- | --------------------------------------------------------------- | ---: |
| Address × Read/Write | Four valid registers and invalid address crossed with operation |   10 |
| PSTRB                | All four-bit combinations                                       |   16 |
| PPROT                | All protection combinations                                     |    8 |
| Response             | Successful and error responses                                  |    2 |
| Wait states          | With and without wait states                                    |    2 |

The compatibility implementation uses hit counters. The reported 100% represents the configured functional hit-counter bins, not RTL code coverage.

## 📁 10. Project Directory Structure

```text
APB4_VERIFICATION/
│
├── DOCUMENTS/
│   └── logs.txt
│
├── RTL/
│   ├── apb4_if.sv
│   ├── apb4_master.sv
│   └── apb4_slave.sv
│
├── SIM/
│   └── run.do
│
├── TB/
│   ├── apb4_agent.sv
│   ├── apb4_assertions.sv
│   ├── apb4_coverage.sv
│   ├── apb4_driver.sv
│   ├── apb4_environment.sv
│   ├── apb4_generator.sv
│   ├── apb4_monitor.sv
│   ├── apb4_pkg.sv
│   ├── apb4_scoreboard.sv
│   ├── apb4_test.sv
│   ├── apb4_transaction.sv
│   └── top.sv
│
└── README.md
```

Waveform screenshots will be added later under `DOCUMENTS/waveforms/`.

## ▶️ 11. Simulation and Execution

### Requirements

- ModelSim Intel FPGA Starter Edition 2020.1.
- Project source files.

### Running the Project

**Step 1: Clone the repository**

```bash
git clone https://github.com/nathishrathod/APB4_VERIFICATION.git
cd APB4_VERIFICATION
```

**Step 2:** Open ModelSim.

**Step 3:** Navigate to the simulation directory in the ModelSim Transcript.

```tcl
cd SIM
```

**Step 4:** Execute the simulation script.

```tcl
do run.do
```

The simulation script compiles the RTL and testbench, starts the simulation, adds the command interface, APB bus and internal signals to the Wave window, and executes the regression.

For detailed transaction-level results, see:

📄 [View Complete Simulation Log](DOCUMENTS/logs.txt)

## 📈 12. Simulation Results

The committed ModelSim regression log records the following results.

| Parameter                       |                             Result |
| ------------------------------- | ---------------------------------: |
| Simulator                       | ModelSim Intel FPGA Edition 2020.1 |
| Total Transfers                 |                                530 |
| Passed Transfers                |                                530 |
| Failed Transfers                |                                  0 |
| Assertion Errors                |                                  0 |
| Address × Read/Write            |                            10 / 10 |
| PSTRB                           |                            16 / 16 |
| PPROT                           |                              8 / 8 |
| Response                        |                              2 / 2 |
| Wait States                     |                              2 / 2 |
| Functional Hit-Counter Coverage |                               100% |
| Final Result                    |                           **PASS** |

\<details> \<summary>\<b>View Regression Summary\</b>\</summary>

```text
=============== FUNCTIONAL COVERAGE ================
Address x Read/Write         10 / 10
PSTRB values (writes)        16 / 16
PPROT values                 8 / 8
Response OK / ERROR          2 / 2
No wait / With wait          2 / 2
TOTAL                        100%

=============== SCOREBOARD SUMMARY ================
Transfers checked : 530
Passed            : 530
Failed            : 0
Assertion errors  : 0

FINAL RESULT      : PASS
```

\</details>

The complete transaction-level output is available in `DOCUMENTS/logs.txt`.

## 🌊 13. Simulation Waveforms

Focused waveform screenshots will be added here to demonstrate important APB4 protocol operations.

The planned waveform captures are:

1. **Overall APB4 Operation** — command interface, SETUP and ACCESS phases, and master response.
2. **Wait-State Verification** — two wait states during an access to address 0x08.
3. **Byte-Strobe Verification** — partial register update using PSTRB.
4. **Error-Response Verification** — invalid address or unprivileged write to 0x0C.

Screenshots will be captured from the actual ModelSim simulation and uploaded to:

`DOCUMENTS`

Example of how a screenshot will be embedded:

```markdown
### 1. Overall APB4 Operation
[![APB4 Overview](DOCUMENTS/01_apb4_overview.png)](DOCUMENTS/01_apb4_overview.png)

### 2. Wait-State Verification
[![Wait State](DOCUMENTS/02_wait_state.png)](DOCUMENTS/02_wait_state.png)

### 3. Byte-Strobe Verification
[![Byte Strobe](DOCUMENTS/03_byte_strobe.png)](DOCUMENTS/03_byte_strobe.png)

### 4. Error-Response Verification
[![Error Response](DOCUMENTS/04_error_response.png)](DOCUMENTS/04_error_response.png)
```

## ⚠️ 14. Project Limitations

- Supports a single APB4 slave.
- Uses a fixed four-register memory map.
- Does not include a multi-slave address decoder.
- Reset is tested only when the bus is idle.
- RTL code coverage is not measured.
- Functional coverage percentage is based on hit counters.
- The verification environment is class-based SystemVerilog, not UVM.

## 🚀 15. Future Enhancements

- Develop a UVM-based verification environment.
- Implement multiple APB slaves with address decoding.
- Verify reset during an active transfer.
- Add additional protocol corner-case scenarios.
- Extend constrained-random and coverage-driven testing.
- Perform RTL code coverage analysis.
- Integrate automated regression testing.

## 🎯 16. Key Learning Outcomes

**RTL Design**

- FSM-based controller design.
- Memory-mapped register implementation.
- Address decoding.
- Byte-level register updates.
- Synchronous reset behavior.

**SystemVerilog**

- Interfaces, classes and objects.
- Mailbox-based communication.
- Transaction generation.
- Modular testbench architecture.

**Design Verification**

- Directed and random testing.
- Self-checking testbenches.
- Reference-model-based scoreboarding.
- Protocol assertions.
- Functional coverage.
- Waveform analysis and debugging.

## 👨‍💻 17. Author

**Nathish Rathod**

B.E. Electronics and Communication Engineering

Interested in ASIC Design Verification, SoC Verification, RTL Design and SystemVerilog-based Verification.

- GitHub: [nathishrathod](https://github.com/nathishrathod)
- LinkedIn: [Nathish Rathod](https://www.linkedin.com/in/nathish-rathod/)

---

⭐ If you find this project useful for learning APB4 protocol design and SystemVerilog verification, feel free to explore the repository.
