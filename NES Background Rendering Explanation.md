# NES Background Rendering: From CHR-ROM to Screen

Your understanding is correct: the linker embeds tile graphics in CHR-ROM, the CPU writes tile indices into PPU nametable RAM, and the PPU fetches the corresponding tile patterns and applies palette colors to render the background.

## 1. The linker places `mario.chr` in CHR-ROM

Assembly source:

```asm
.segment "CHARS"
.incbin "mario.chr"
```

Linker configuration (`nes.cfg`):

```cfg
CHR: start = $0000, size = $2000, type = ro, file = %O, fill = yes, fillval = $00;
```

```cfg
CHARS: load = CHR, type = ro, optional = yes;
```

- `.incbin` includes the raw bytes of `mario.chr` at assembly time.
- The linker places the `CHARS` segment in the 8 KB CHR section of the `.nes` ROM image.
- `$0000` here is the start of the PPU pattern-table address range, **not** the beginning of the entire `.nes` file.
- For this ROM layout, the CHR section follows the 16-byte header and 32 KB PRG-ROM.
- On a compatible CHR-ROM cartridge (for example, mapper 0), the PPU can read these bytes directly through the cartridge's CHR mapping. The CPU does not copy CHR-ROM into PPU RAM.

## 2. The CPU writes tile indices into nametable RAM

In `Reset`:

```asm
ldx #$20
stx PPU_ADDR
ldx #$00
stx PPU_ADDR
jsr LoadBackground
```

This sets the PPU address to `$2000`, the start of the first nametable.

Inside `LoadBackground`:

```asm
lda BackgroundData,y
sta PPU_DATA
```

The CPU reads a tile index from `BackgroundData` in PRG-ROM and writes it to nametable RAM through the PPU data port. Assuming PPU address increment is 1, each write advances to the next nametable byte.

For example:

```asm
.byte $24
```

means **tile index `$24` (decimal 36)**, not the tile's pixel data.

**Note:** Your current `cpy #255` loop copies 255 bytes, from `$2000` through `$20FE`. Your supplied eight rows contain 256 bytes. A full nametable has 960 tile indices plus 64 attribute bytes.

## 3. The PPU reads the nametable

During background rendering, the PPU fetches nametable entries to determine which tile appears at each background position.

If an entry contains `$24`, the PPU selects tile 36 from the configured background pattern table.

## 4. The PPU determines the CHR-ROM pattern address

Your code:

```asm
lda #%10010000
sta PPU_CTRL
```

sets `PPUCTRL` bit 4, selecting background pattern table 1 at `$1000`.

Each NES tile occupies 16 bytes of pattern data (two 8-byte bitplanes).

```text
Pattern table base = $1000
Tile index         = $24

Each tile size in pixels = 8X8 = 64 pixels 
Each pixel               = 2 bit(0/1)
size of tile in bits     = 128
Bytes per tile           = 16 ($10)

Tile address = $1000 + ($24 * $10)
             = $1000 + $0240
             = $1240
```

The PPU fetches the relevant pattern bytes from the cartridge CHR-ROM mapped at PPU address `$1240`.

## 5. The PPU determines pixel colors and renders

The PPU combines four sources:

| Source | Purpose |
|---|---|
| Nametable RAM | Chooses which tile appears at a background position |
| CHR-ROM pattern table | Provides the tile's 2-bit pixel patterns |
| Attribute table | Selects a background palette for the tile region |
| Palette RAM | Provides the NES color indices used for display |

Your `LoadPalette` routine writes 32 palette bytes beginning at PPU address `$3F00`.

The PPU does not fetch all 16 bytes and draw the entire tile in one instant; it fetches pattern information as part of its rendering pipeline and outputs pixels over time.

## Summary

1. **Assembly/linking:** `mario.chr` becomes CHR-ROM data in the cartridge image.
2. **CPU initialization:** `LoadPalette` writes color entries to PPU palette RAM.
3. **CPU initialization:** `LoadBackground` writes tile indices to nametable RAM at `$2000`.
4. **PPU rendering:** The PPU reads a tile index from the nametable.
5. **Pattern lookup:** The PPU uses the selected pattern-table base plus `tile index * 16` to locate pattern data in CHR-ROM.
6. **Pixel output:** The PPU combines pattern bits, attribute-table palette selection, and palette RAM to render the background.

**Key distinction:** CHR-ROM stores tile patterns; nametable RAM stores tile placement; palette RAM stores colors.
