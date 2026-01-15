INCLUDE "hardware.inc"

SECTION "Header", ROM0[$100]
	jp EntryPoint
	ds $150 - @, 0 ; Make room for the header

EntryPoint:
  ; do nothing

WaitVBlank:
	;   while (*rLY < 144) {}
	ld a, [rLY]
	cp 144
	jp c, WaitVBlank

	; Turn the LCD off
	ld a, 0
	ld [rLCDC], a

	; Copy the tile data
	ld de, Tiles
	ld hl, $9000
	ld bc, TilesEnd - Tiles
CopyTiles:
	ld a, [de]
	ld [hli], a
	inc de
	dec bc
	ld a, b
	or a, c
	jp nz, CopyTiles

	; Clear the nintendo logo
	ld a, 0
	ld hl, $9904
REPT 13
	ld [hli], a
ENDR
	ld hl, $9924
REPT 13
	ld [hli], a
ENDR

	; Write the hello world
	ld bc, HelloMessage
	ld hl, $98E4
PrintMessage:
	ld a, [bc]
	inc bc
	sub 32
	jp c, DonePrintMessage
	ld [hli], a
	jp PrintMessage
DonePrintMessage:

	; Turn the LCD on
	ld a, LCDCF_ON | LCDCF_BGON
	ld [rLCDC], a

	; During the first (blank) frame, initialize display registers
	ld a, %11111100
	ld [rBGP], a

Done:
	jp Done

SECTION "Tile data", ROM0

Tiles:
	INCBIN "tiles.2bpp"
TilesEnd:

SECTION "Strings", ROM0

HelloMessage:
	DB "Hello, world!\0"