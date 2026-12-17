;Write iNES 16byte header that tells what type of cartridge you are trying to emulate
;Goto NSDev_wiki and search for iNES header to get details on header layout

.segment "HEADER"
.org  $7FF0                ;start of the header
.byte $4E,$45,$53,$1A      ;Initialized 4 bytes with characters 'N', 'E', 'S', '\n' 
.byte $02                  ;2 16KB blocks are available Program ROM size is 32KB
.byte $1                   ;1 8KB block for character ROM
.byte %00000000            ;horizontal mirroring, no battery, no mapper (check wiki for details of flags6 8 bits)
.byte %00000000            ;mapper 0, play choise, NES2.0 (check wiki for details of flags7 8 bits)
.byte $00                  ;Program RAM size
.byte $00                  ;NTSC  
.byte $00                  ;No Program RAM
.byte $00,$00,$00,$00,$00  ;Unused padding to complete 16 bytes of header

.segment "CODE"
.org  $8000                ;Start of the Program ROM 
;ToDo Game Code

RESET:
    sei                    ;Disable all IRQ requests
    cld                    ;Clear Decimal mode flag (in our case BCD is disabled so its just nop)
    ldx #$FF
    txs                    ;Initialize stack pointer at $01FF, stack pointer holds lower 8 bits of start of stack address 

    lda #0                 ;load accumulator with value 0 Memory->Accumulator
    ldx #$FF               ;load X register with value FF (this will act as a counter)

MemLoop:                   ;This method is called as zero indexed paging
    sta $0,x               ;store value in accumulator  at memory[00 + FF] = 0, next iteration memory[00+FE] = 0
    dex                    ;decrement value in x
    bne MemLoop            ;If the result of dec is not zero then jump to MemLoop, note this logic still not clearing $0000 location
NMI:
    rti                    ;return

IRQ:
    rti                    ;return

;Everytime 6502 is powered on it first jumps to address $FFFA and look for vectors
;vectors are basically addresses of interrupt handlers.
;On power on RESET handler will be called 
.segment "VECTORS"
.org $FFFA 
.word NMI
.word RESET
.word IRQ

