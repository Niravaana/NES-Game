;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Reset handler (called when the NES resets or powers on)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

.macro INIT_NES
    sei                      ; Disable all IRQ interrupts
    cld                      ; Clear decimal mode (not supported by the NES)
    ldx #$FF
    txs                      ; Initialize the stack pointer at address $FF

    inx                      ; X = 0
    stx PPU_CTRL             ; Disable NMI
    stx PPU_MASK             ; Disable rendering (masking background and sprites)
    stx DMC_IRQ              ; Disable DMC IRQs

    lda #$40
    sta APU_FRAME_IRQ        ; Disable APU frame IRQ

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; We need to wait 30K cycles before PPU stabilizes and we can send it work
; 2 wait for 1st vblank is achieving it
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
Wait1stVBlank:               ; Wait for the first VBlank from the PPU
    bit PPU_STATUS           ; Perform a bit-wise check with the PPU_STATUS port
                             ; 7th bit set then we are in vblank (7th bit is sign bit in a byte)
    bpl Wait1stVBlank        ; Loop until bit-7 (sign bit) is 1 (inside VBlank)

    txa                      ; A = 0
ClearRAM:
    sta $0000,x              ; Zero RAM addresses from $0000 to $00FF
    sta $0100,x              ; Zero RAM addresses from $0100 to $01FF
    sta $0200,x              ; Zero RAM addresses from $0200 to $02FF
    sta $0300,x              ; Zero RAM addresses from $0300 to $03FF
    sta $0400,x              ; Zero RAM addresses from $0400 to $04FF
    sta $0500,x              ; Zero RAM addresses from $0500 to $05FF
    sta $0600,x              ; Zero RAM addresses from $0600 to $06FF
    sta $0700,x              ; Zero RAM addresses from $0700 to $07FF
    inx
    bne ClearRAM

Wait2ndVBlank:               ; Wait for the second VBlank from the PPU
    bit PPU_STATUS           ; Perform a bit-wise check with the PPU_STATUS port
    bpl Wait2ndVBlank        ; Loop until bit-7 (sign bit) is 1 (inside VBlank)
    
.endmacro    