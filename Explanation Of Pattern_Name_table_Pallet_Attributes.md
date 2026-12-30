# How Nametable, Pattern Table, Palette, and Attribute All Tied In Together?

## The big picture

To draw a background pixel, the NES PPU combines four kinds of information:

1. **Nametable:** Which 8×8 tile goes at this position on the screen?
2. **Pattern table (CHR):** What is the 2-bit pixel value inside that tile?
3. **Attribute table:** Which of the four background palettes applies to this 2×2-tile area?
4. **Palette RAM:** Which actual NES color corresponds to that pixel value in the selected palette?

The nametable chooses the tile; the pattern table gives the pixel's value; the attribute table chooses the palette; palette RAM provides the displayed color.

## 1. Nametable: choose a tile

Your background data includes tile indices such as:

```asm
BackgroundData:
.byte $24,$24,$24,$24,$24,$24,$24,$24,$24,$36,$37
```

A nametable entry of `$36` tells the PPU to draw tile number `$36` from the currently selected background pattern table. It does **not** specify a color.

Your code sets PPUCTRL bit 4:

```asm
lda #%10010000
sta PPU_CTRL
```

That selects the background pattern table starting at PPU address `$1000`.

Each tile uses 16 bytes, so tile `$36` begins at:

```text
$1000 + ($36 × $10) = $1360
```

Its low bitplane is at `$1360`–`$1367`; its high bitplane is at `$1368`–`$136F`.

## 2. Pattern table: where the pixel value `10` comes from

Your program includes:

```asm
.segment "CHARS"
.incbin "mario.chr"
```

CHR data defines the pixel patterns. Each tile is 8×8 pixels and occupies **16 bytes**:

- First 8 bytes: one low-bit row per byte.
- Next 8 bytes: one high-bit row per byte.

For a particular row, imagine the two corresponding bytes are:

```asm
; Example row, not necessarily from mario.chr
; Low bitplane:  %10110010
; High bitplane: %01100100
```

Read matching bits from left to right (most-significant bit first):

| Pixel position | Low bit | High bit | Combined pixel value |
|---|---:|---:|---|
| 0 | 1 | 0 | `01` = 1 |
| 1 | 0 | 1 | `10` = 2 |
| 2 | 1 | 1 | `11` = 3 |

**The `10` comes from the two CHR bitplanes:** high bit `1`, low bit `0`. It is a **palette entry index**, not an NES color code.

Possible pixel values are `00`, `01`, `10`, and `11` (0 through 3).

## 3. Attribute table: choose one background palette

Each attribute byte covers a **4×4 tile area**, divided into four **2×2 tile quadrants**. Each quadrant gets a 2-bit palette selector:

| Attribute bits | Quadrant | Palette selector |
|---|---|---|
| 1–0 | Top-left | 0–3 |
| 3–2 | Top-right | 0–3 |
| 5–4 | Bottom-left | 0–3 |
| 7–6 | Bottom-right | 0–3 |

For example:

```asm
.byte %11100100
```

This selects palette 0 for the top-left quadrant, palette 1 for top-right, palette 2 for bottom-left, and palette 3 for bottom-right.

For nametable 0, the attribute table starts at **PPU address `$23C0`**, which is `$2000 + $03C0`. A full attribute table occupies **64 bytes** (`$23C0`–`$23FF`).

The attribute table does **not** directly select a single color. It chooses which four-entry background palette a region uses.

## 4. Palette RAM: map pixel index to NES color

Suppose the attribute table chooses **background palette 2**, defined as:

```asm
.byte $0F,$11,$21,$31  ; Background palette 2
```

Then:

| CHR pixel value | Palette entry | NES color code |
|---|---:|---|
| `00` | 0 | Universal background color (`$0F` in this example) |
| `01` | 1 | `$11` |
| `10` | 2 | `$21` |
| `11` | 3 | `$31` |

**Important nuance:** For background pixels with value `00`, the PPU uses the universal background color at `$3F00`, regardless of which background palette the attribute table selected. The first entry of each four-byte background palette is not an independent color for that palette.

Thus, if the CHR pixel is `10` (decimal 2) and the attribute selects palette 2, the displayed color comes from **palette 2, entry 2**, whose value here is **`$21`**.

`$21` is an NES palette color code, not an RGB value.

## 5. Putting it all together for your Mario program

For a particular screen pixel:

1. The PPU finds the corresponding nametable cell and reads tile index **`$36`**.
2. With the background pattern table at `$1000`, it finds tile `$36`'s pattern bytes beginning at **`$1360`**.
3. It reads the pixel's low and high pattern bits. Suppose they combine into **`10`** (decimal 2).
4. It reads the appropriate 2-bit selector from the attribute table. Suppose that selector is **`10`**, meaning **background palette 2**.
5. It looks up **entry 2** of background palette 2. With the sample palette above, the stored NES color code is **`$21`**.
6. The PPU displays that color for the pixel.

Notice that the two `10` values come from **different places**:

- `10` from **CHR** = color *entry* 2 within a palette.
- `10` from the **attribute table** = background *palette* 2.

Together they identify the chosen color entry.
