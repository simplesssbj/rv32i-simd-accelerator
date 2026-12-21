# RV32I-Based Custom SIMD AI Accelerator SoC — Architecture Specification

## 1. System Overview

A lightweight System-on-Chip (SoC) combining a single-cycle RV32I CPU with a 4-lane SIMD multiply-accumulate (MAC) accelerator for signed 4×4 integer matrix multiplication (`C = A × B`).

```text
 +--------------------+  instr fetch   +----------------------+
 |      RV32I CPU     |<-------------->|  Instruction Memory  |
 |   (single-cycle)   |                |     0x0000_0000      |
 +---------+----------+                +----------------------+
           |  data bus (addr / wdata / rdata / we / re)
           v
 +----------------------+
 |   Address Decoder    |
 +-----+-----------+----+
       |           |
       v           v
 +-------------+  +----------------------+  START, addresses  +-------------------+
 | Scratchpad  |  |  MMIO Control Regs   |------------------->|   4-Lane SIMD     |
 | 0x0001_0000 |  |     0x0002_0000      |<-------------------|    MAC Engine     |
 | (dual-port) |  +----------------------+    BUSY, DONE      +---------+---------+
 +------+------+                                                        |
        ^                Port B: matrix data access                     |
        +---------------------------------------------------------------+
```

![System block diagram](RV32I_SIMD_SoC_Block_Diagram.png)

## 2. Data Formats & Arithmetic Rules

- **Matrix dimensions:** 4 × 4, stored in **row-major order**.
- **Inputs (`A`, `B`):** signed 16-bit integers (`int16`, `-32768` to `32767`).
- **Accumulators / outputs (`C`):** signed 32-bit integers (`int32`).
- **Overflow behavior:** standard two's complement 32-bit wrap-around (matches the Python reference model).

## 3. Memory Map (32-bit, Byte-Addressed)

| Address Range | Region | Size | Access |
| :--- | :--- | :--- | :--- |
| `0x0000_0000` – `0x0000_03FF` | Instruction Memory | 1 KB | Read (CPU fetch) |
| `0x0001_0000` – `0x0001_03FF` | Scratchpad Memory (`A`, `B`, `C`) | 1 KB | R/W (CPU & SIMD) |
| `0x0002_0000` – `0x0002_00FF` | Accelerator Control Registers (MMIO) | 256 B | R/W (CPU) |

### Scratchpad Layout

One 32-bit word (4 bytes) per matrix element, for simple addressing:

| Matrix | Address Range | Size |
| :--- | :--- | :--- |
| `A` | `0x0001_0000` – `0x0001_003F` | 64 bytes |
| `B` | `0x0001_0040` – `0x0001_007F` | 64 bytes |
| `C` | `0x0001_0080` – `0x0001_00BF` | 64 bytes |

## 4. Accelerator Register Map (MMIO Base: `0x0002_0000`)

| Offset | Address | Name | R/W | Reset | Description |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `0x00` | `0x0002_0000` | `SRC_A_ADDR` | R/W | `0x0` | Base address of Matrix `A` |
| `0x04` | `0x0002_0004` | `SRC_B_ADDR` | R/W | `0x0` | Base address of Matrix `B` |
| `0x08` | `0x0002_0008` | `DST_ADDR` | R/W | `0x0` | Base address of Matrix `C` |
| `0x0C` | `0x0002_000C` | `CTRL` | W | `0x0` | Bit `0`: `START` (write `1` to start; self-clearing) |
| `0x10` | `0x0002_0010` | `STATUS` | R | `0x0` | Bit `0`: `BUSY`, Bit `1`: `DONE` (clears on `START`) |

## 5. Minimum RV32I Instruction Subset

| Format | Opcode | Instructions |
| :--- | :--- | :--- |
| R-type | `0x33` | `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SLT` |
| I-type (ALU) | `0x13` | `ADDI`, `ANDI`, `ORI`, `XORI`, `SLLI`, `SRLI`, `SLTI` |
| I-type (load) | `0x03` | `LW` |
| S-type (store) | `0x23` | `SW` |
| B-type (branch) | `0x63` | `BEQ`, `BNE`, `BLT` |
| U-type | `0x37` | `LUI` |
| J-type | `0x6F` | `JAL` |
| I-type (jump) | `0x67` | `JALR` |

### Key RV32I Notes

- Register `x0` is hardwired to `0` (writes to `rd == 0` are ignored).
- Memory is byte-addressed (`PC` increments by `4` per instruction).
- `B`-type and `J`-type immediates are shifted left by 1 (`imm[0] = 0`).