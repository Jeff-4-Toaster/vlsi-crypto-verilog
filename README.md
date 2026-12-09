# VLSI Cryptographic Hardware Modules (Verilog)

**VLSI 密碼學硬體模組設計（Verilog RTL）**

Area-efficient Verilog RTL implementations of symmetric cryptographic hardware primitives, functionally verified with Icarus Verilog.

本專案收錄兩個以面積最佳化為導向的對稱式密碼學硬體模組（Verilog RTL），並已透過 Icarus Verilog 完成官方測試向量之功能模擬驗證。

---

## Overview / 模組總覽

| Module / 模組 | Top Entity | Testbench | Architecture / 架構特色 |
| :--- | :--- | :--- | :--- |
| **SIMON 128/192 Block Cipher** ([`SimonBC.v`](./SimonBC.v)) | `SCipher` | [`SimonBCTB.v`](./SimonBCTB.v) (`simonTB`) | Iterative 4-state FSM, 69 rounds, on-the-fly key expansion / 疊代式 4 狀態 FSM，69 回合運算與即時金鑰擴展 |
| **AES SubBytes / S-Box** ([`SubByte.v`](./SubByte.v)) | `subByte` | [`SubByteTB.v`](./SubByteTB.v) (`tb`) | Pure combinational composite-field arithmetic $\text{GF}(2^8) \to \text{GF}(((2^2)^2)^2)$, LUT-free / 純組合邏輯複合體運算，免除 256×8 ROM 查找表 |

### Repository Structure / 檔案結構

```text
.
├── .gitignore
├── README.md
├── SimonBC.v      # SIMON 128/192 block cipher RTL (SCipher)
├── SimonBCTB.v    # SIMON 128/192 testbench (simonTB)
├── SubByte.v      # Composite-field AES S-Box RTL (subByte)
└── SubByteTB.v    # AES S-Box testbench (tb)
```

---

## 1. SIMON 128/192 Block Cipher (`SimonBC.v`)

### Design Highlights / 設計重點

- **Specification / 規格**：Implements the NSA SIMON 128/192 lightweight block cipher (128-bit data block, 192-bit key with $m = 3$ 64-bit key words, $T = 69$ rounds, constant sequence $z_3$).
  實作 NSA SIMON 128/192 輕量級區塊加密演算法（128-bit 明文區塊、192-bit 金鑰分為 3 組 64-bit 暫存器、共 69 個加密回合、使用常數序列 $z_3$）。
- **Iterative Datapath & FSM / 疊代式資料路徑與有限狀態機**：Controlled by a 4-state FSM (`IDLE`, `LOAD`, `ROUND`, `DONE`) that reuses a single Feistel round datapath across 69 clock cycles (`counter` from `0` to `68`, plus 1 `LOAD` cycle = 70 cycles total computation) to minimize hardware area.
  採用 4 狀態 FSM（`IDLE`、`LOAD`、`ROUND`、`DONE`）重複使用單一回合運算單元（1 個 `LOAD` 週期 + 69 個 `ROUND` 週期，共 70 個時脈週期完成加密），大幅降低晶片面積需求。
- **On-the-Fly Key Schedule / 即時金鑰排程**：Uses a 3×64-bit shift-register bank (`key[2:0]`) with combinational right rotations (`ROR3`, `ROR1`), XOR operations, constant `64'hfffffffffffffffc`, and 62-bit $z_3$ wraparound indexing (`countertmp`).
  利用 3 組 64-bit 移位暫存器（`key[2:0]`）搭配位元右旋、XOR、常數 `64'hfffffffffffffffc` 與 62-bit $z_3$ 循環索引（`countertmp`），於每回合即時產生子金鑰而無需額外金鑰儲存記憶體。
- **Round Function / 回合函數**：Pure combinational Feistel function $f(L) = (\text{ROL}_1(L) \mathbin{\&} \text{ROL}_8(L)) \oplus \text{ROL}_2(L)$ implemented via bit-slicing and bitwise logic.

### Port Interface (`SCipher`) / 連接埠定義

| Port | Direction | Width | Description / 說明 |
| :--- | :--- | :--- | :--- |
| `clk` | `input` | 1 | System clock (rising-edge triggered) / 系統時脈（正緣觸發） |
| `rst` | `input` | 1 | Synchronous active-high reset / 同步高電位重置 |
| `in` | `input` | 1 | Start & handshake signal (`IDLE` → `LOAD` when high; holds `DONE` until low) / 啟動與交握控制訊號 |
| `block` | `input` | `[127:0]` | 128-bit plaintext input (`{L, R}`) / 128-bit 明文輸入 |
| `key_in` | `input` | `[191:0]` | 192-bit cipher key (`{key[2], key[1], key[0]}`) / 192-bit 金鑰輸入 |
| `encrypted` | `output reg` | `[127:0]` | 128-bit ciphertext output / 128-bit 密文輸出 |
| `finish` | `output` | 1 | Asserted high when `state == DONE` / 加密完成旗標 |

### Verified Official NSA Test Vector / 官方測試向量驗證 (`SimonBCTB.v`)

- **Plaintext (`block`)**: `128'h206572656874206e6568772065626972`
- **Key (`key_in`)**: `192'h17161514131211100f0e0d0c0b0a09080706050403020100`
- **Ciphertext (`encrypted`, verified at `finish == 1`)**: `128'hc4ac61effcdc0d4f6c9c8d6e2597b85b`

---

## 2. Composite-Field AES S-Box (`SubByte.v`)

### Design Highlights / 設計重點

- **LUT-Free Combinational Architecture / 免查找表純組合邏輯架構**：Implements the AES SubBytes byte substitution (`in[7:0]` → `out[7:0]`)—multiplicative inversion in $\text{GF}(2^8)$ followed by the FIPS-197 affine transformation—using **composite-field arithmetic** $\text{GF}(2^8) \cong \text{GF}(((2^2)^2)^2)$ instead of a 256×8-bit ROM/lookup table, significantly reducing gate count in ASIC synthesis.
  透過複合有限體同構映射 $\text{GF}(2^8) \cong \text{GF}(((2^2)^2)^2)$ 實作 AES S-Box（$\text{GF}(2^8)$ 乘法反元素與仿射變換），以純組合邏輯取代傳統 256×8-bit ROM 查找表，有效縮減 ASIC 閘數與面積。
- **Three-Stage Modular Hierarchy / 三階段模組化階層**：
  1. `mapping_stage1` (`M1`): Isomorphic mapping from $\text{GF}(2^8)$ to $\text{GF}((2^4)^2)$ with common subexpression sharing (`x_61`, `x_4321`, `x_76`, `x_21`, `x_75`) to reduce XOR gate count.
     由 $\text{GF}(2^8)$ 映射至 $\text{GF}((2^4)^2)$，並透過共用子運算式減少 XOR 邏輯閘數。
  2. `mapping_stage2` (`M2`): Multiplicative inversion in $\text{GF}((2^4)^2)$ decomposed hierarchically into `GF4_mul` ($\text{GF}(2^4)$ multiplier), constant $\lambda$ scaling, `GF22_mul` ($\text{GF}(2^2)$ multiplier), and $\text{GF}(2^2)$ inversion.
     將 $\text{GF}((2^4)^2)$ 反元素運算遞迴拆解為 `GF4_mul`、常數 $\lambda$ 乘法、`GF22_mul` 與 $\text{GF}(2^2)$ 反元素。
  3. `mapping_stage3` (`M3`): Inverse isomorphic mapping back to $\text{GF}(2^8)$ (with shared XOR terms `x_54`, `x_62`, `x_4321`, `x_651`) fused with the AES affine transformation (including the `8'h63` constant).
     進行逆同構映射回 $\text{GF}(2^8)$，並整合 FIPS-197 仿射變換輸出最終 S-Box 結果。

### Verified FIPS-197 Test Vectors / FIPS-197 測試向量驗證 (`SubByteTB.v`)

All 11 test vectors in `SubByteTB.v` pass functional simulation:

| Input (`in`) | Output (`out`) | Input (`in`) | Output (`out`) |
| :---: | :---: | :---: | :---: |
| `8'h53` | `8'hed` | `8'h3c` | `8'heb` |
| `8'ha4` | `8'h49` | `8'h77` | `8'hf5` |
| `8'h01` | `8'h7c` | `8'h9a` | `8'hb8` |
| `8'hff` | `8'h16` | `8'hc0` | `8'hba` |
| `8'h00` | `8'h63` | `8'he1` | `8'hf8` |
| `8'h12` | `8'hc9` | | |

---

## Simulation & Verification / 模擬與驗證方式

Compile and run functional simulations using **Icarus Verilog** (`iverilog` / `vvp`), and optionally inspect waveforms with **GTKWave**:

```bash
# 1. SIMON 128/192 Block Cipher
iverilog -o simon.out SimonBC.v SimonBCTB.v
vvp simon.out
gtkwave simonwf.vcd

# 2. Composite-Field AES S-Box
iverilog -o SubBytes.out SubByte.v SubByteTB.v
vvp SubBytes.out
gtkwave sBox.vcd
```
