# VLSI 密碼學硬體模組設計（Verilog RTL）

本專案收錄兩個以面積最佳化為導向的對稱式密碼學硬體模組（Verilog RTL），並已透過 Icarus Verilog 完成官方測試向量之功能模擬驗證。

---

## 模組總覽

| 模組 | Top Module | Testbench | 架構特色 |
| :--- | :--- | :--- | :--- |
| **SIMON 128/192 區塊加密器** ([`SimonBC.v`](./SimonBC.v)) | `SCipher` | [`SimonBCTB.v`](./SimonBCTB.v) (`simonTB`) | 疊代式 4 狀態 FSM、69 回合運算、即時金鑰擴展（On-the-fly Key Schedule） |
| **AES SubBytes / S-Box** ([`SubByte.v`](./SubByte.v)) | `subByte` | [`SubByteTB.v`](./SubByteTB.v) (`tb`) | 純組合邏輯複合體運算 $\text{GF}(2^8) \to \text{GF}(((2^2)^2)^2)$，免除 256×8 ROM 查找表 |

### 檔案結構

```text
.
├── .gitignore
├── README.md
├── SimonBC.v      # SIMON 128/192 區塊加密器 RTL (SCipher)
├── SimonBCTB.v    # SIMON 128/192 Testbench (simonTB)
├── SubByte.v      # Composite-Field AES S-Box RTL (subByte)
└── SubByteTB.v    # AES S-Box Testbench (tb)
```

---

## 1. SIMON 128/192 區塊加密器 (`SimonBC.v`)

### 設計重點

- **演算法規格**：實作 NSA SIMON 128/192 輕量級區塊加密演算法（128-bit 明文區塊、192-bit 金鑰分為 $m = 3$ 組 64-bit 暫存器、共 $T = 69$ 個加密回合、使用常數序列 $z_3$）。
- **疊代式資料路徑與有限狀態機（FSM）**：採用 4 狀態 FSM（`IDLE`、`LOAD`、`ROUND`、`DONE`）重複使用單一 Feistel 回合運算單元。`LOAD` 載入輸入後，執行 69 個 `ROUND` 週期（`counter` 由 `0` 計數至 `68`，合計 70 個時脈週期完成運算），有效精簡硬體面積。
- **即時金鑰擴展（On-the-fly Key Schedule）**：利用 3×64-bit 移位暫存器陣列（`key[2:0]`）搭配位元右旋（`ROR3`、`ROR1`）、XOR、常數 `64'hfffffffffffffffc` 與 62-bit $z_3$ 循環索引（`countertmp`），於每回合即時產生子金鑰，無需額外金鑰儲存記憶體。
- **回合函數**：以純組合位元運算實作 Feistel 函數 $f(L) = (\text{ROL}_1(L) \mathbin{\&} \text{ROL}_8(L)) \oplus \text{ROL}_2(L)$。

### 連接埠定義 (`SCipher`)

| Port | 方向 | 位元寬度 | 說明 |
| :--- | :--- | :--- | :--- |
| `clk` | `input` | 1 | 系統時脈（正緣觸發） |
| `rst` | `input` | 1 | 同步高電位重置 |
| `in` | `input` | 1 | 啟動與交握控制訊號（高電位時由 `IDLE` 進入 `LOAD`；完成後維持於 `DONE` 直到拉低） |
| `block` | `input` | `[127:0]` | 128-bit 明文輸入（`{L, R}`） |
| `key_in` | `input` | `[191:0]` | 192-bit 加密金鑰輸入（`{key[2], key[1], key[0]}`） |
| `encrypted` | `output reg` | `[127:0]` | 128-bit 密文輸出 |
| `finish` | `output` | 1 | 加密完成旗標（當 `state == DONE` 時輸出高電位） |

### 官方 NSA 測試向量驗證 (`SimonBCTB.v`)

- **明文 (`block`)**：`128'h206572656874206e6568772065626972`
- **金鑰 (`key_in`)**：`192'h17161514131211100f0e0d0c0b0a09080706050403020100`
- **預期與模擬輸出密文 (`encrypted`，於 `finish == 1`)**：`128'hc4ac61effcdc0d4f6c9c8d6e2597b85b`

---

## 2. 複合有限體 AES S-Box (`SubByte.v`)

### 設計重點

- **免查找表（LUT-Free）純組合邏輯架構**：透過複合有限體同構映射 $\text{GF}(2^8) \cong \text{GF}(((2^2)^2)^2)$ 實作 AES SubBytes 位元組替換（`in[7:0]` → `out[7:0]`），以純組合邏輯完成 $\text{GF}(2^8)$ 乘法反元素與 FIPS-197 仿射變換，取代傳統 256×8-bit ROM 查找表，大幅降低 ASIC 合成閘數與面積。
- **三階段模組化階層**：
  1. `mapping_stage1` (`M1`)：將輸入由 $\text{GF}(2^8)$ 同構映射至 $\text{GF}((2^4)^2)$，並透過共用子運算式（`x_61`、`x_4321`、`x_76`、`x_21`、`x_75`）減少 XOR 邏輯閘數。
  2. `mapping_stage2` (`M2`)：在 $\text{GF}((2^4)^2)$ 上進行乘法反元素運算，遞迴拆解為 `GF4_mul`（$\text{GF}(2^4)$ 乘法器）、常數 $\lambda$ 縮放、`GF22_mul`（$\text{GF}(2^2)$ 乘法器）與 $\text{GF}(2^2)$ 反元素運算。
  3. `mapping_stage3` (`M3`)：進行逆同構映射回 $\text{GF}(2^8)$（共用 XOR 項目 `x_54`、`x_62`、`x_4321`、`x_651`），並整合 FIPS-197 仿射變換（含常數 `8'h63`）輸出最終 S-Box 結果。

### FIPS-197 測試向量驗證 (`SubByteTB.v`)

`SubByteTB.v` 內共驗證 11 組測試向量，模擬輸出全數相符：

| 輸入 (`in`) | 輸出 (`out`) | 輸入 (`in`) | 輸出 (`out`) |
| :---: | :---: | :---: | :---: |
| `8'h53` | `8'hed` | `8'h3c` | `8'heb` |
| `8'ha4` | `8'h49` | `8'h77` | `8'hf5` |
| `8'h01` | `8'h7c` | `8'h9a` | `8'hb8` |
| `8'hff` | `8'h16` | `8'hc0` | `8'hba` |
| `8'h00` | `8'h63` | `8'he1` | `8'hf8` |
| `8'h12` | `8'hc9` | | |

---

## 模擬與驗證方式

可使用 **Icarus Verilog**（`iverilog` / `vvp`）進行編譯與功能模擬，並可搭配 **GTKWave** 檢視輸出波形：

```bash
# 1. SIMON 128/192 區塊加密器
iverilog -o simon.out SimonBC.v SimonBCTB.v
vvp simon.out
gtkwave simonwf.vcd

# 2. 複合有限體 AES S-Box
iverilog -o SubBytes.out SubByte.v SubByteTB.v
vvp SubBytes.out
gtkwave sBox.vcd
```
