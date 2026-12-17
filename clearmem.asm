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