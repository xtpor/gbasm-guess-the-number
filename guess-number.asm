INCLUDE "hardware.inc"

DEF PROMPT_X EQU 1
DEF PROMPT_Y EQU 4

DEF COUNT_Y EQU 16

SECTION "Header", ROM0[$100]
	jp EntryPoint
	ds $150 - @, 0 ; Make room for the header

EntryPoint:
	ld sp, $DFFF  ; Set stack pointer to top of WRAM

	; initialize global variable
	ld a, $00
	ld [wJoypad], a
	ld [wJoypadLast], a

	call WaitVBlank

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

	; clear the first 18 rows on the tilemap
	ld bc, 18 * 32
	ld hl, _SCRN0
:	ld a, 0
	ld [hli], a
	dec bc
	ld a, b
	or c
	jp nz, :-

	ld bc, 2+(7*32)
	ld de, TitleMessage
	call PrintString

	ld bc, 6+(10*32)
	ld de, StartMessage
	call PrintString

	; Turn the LCD on
	ld a, LCDCF_ON | LCDCF_BGON
	ld [rLCDC], a

	; During the first (blank) frame, initialize display registers
	ld a, %11111100
	ld [rBGP], a

:	call ReadJoypad
	ld a, [wJoypad]
	and %00010000 ; check for A
	jp z, :-

	; initialize the random answer
	ld a, [rDIV]
.loop
	cp 100
	jp c, .break
	sub 100
	jp .loop
.break

	ld b, 0
.loop2
	cp 10
	jp c, .break2
	sub 10
	inc b
	jp .loop2
.break2

	swap b
	or b

	ld [wAnswer], a

	ld a, $50
	ld [wGuess], a

	ld a, $00
	ld [wRangeLow], a

	ld a, $99
	ld [wRangeHigh], a

	ld a, $00
	ld [wGuessCount], a

	call WaitVBlank

	ld bc, 2+(7*32)
	ld a, 16
	call ClearScreen

	ld bc, 6+(10*32)
	ld a, 7
	call ClearScreen

	ld bc, 1+(1*32)
	ld de, Prompt1Message
	call PrintString

	ld bc, 1+(2*32)
	ld de, Prompt2Message
	call PrintString

	ld bc, 1+(COUNT_Y*32)
	ld de, Prompt5Message
	call PrintString
	
	; ld a, [wAnswer]
	; ld bc, 2+(1*32)
	; call PrintNumber

GameLoop:

	call WaitVBlank

	ld a, [wRangeLow]
	ld bc, PROMPT_X+(PROMPT_Y*32)
	call PrintNumber

	ld bc, PROMPT_X+2+(PROMPT_Y*32)
	ld de, Prompt3Message
	call PrintString

	ld a, [wRangeHigh]
	ld bc, PROMPT_X+5+(PROMPT_Y*32)
	call PrintNumber

	ld bc, PROMPT_X+((PROMPT_Y+2)*32)
	ld de, Prompt4Message
	call PrintString

	ld a, [wGuess]
	ld bc, (PROMPT_X+7)+((PROMPT_Y+2)*32)
	call PrintNumber

	ld a, [wGuessCount]
	ld bc, 8+(COUNT_Y*32)
	call PrintNumber

	call ReadJoypad

	; if the joypad was pressed, ignore the repeated input
	ld a, [wJoypadLast]
	or a
	jp nz, .break

	ld a, [wJoypad]
	ld b, a

	ld a, b
	and %00010000 ; A
	jp nz, .caseA

	ld a, b
	and %00001000 ; down
	jp nz, .caseDown

	ld a, b
	and %00000100 ; up
	jp nz, .caseUp

	ld a, b
	and %00000010 ; left
	jp nz, .caseLeft

	ld a, b
	and %00000001 ; right
	jp nz, .caseRight

	jp .break

.caseA

	; increment guess count
	ld a, [wGuessCount]
	inc a
	daa
	ld [wGuessCount], a

	; check 
	ld a, [wAnswer]
	ld b, a
	ld a, [wGuess]
	cp b

	jp z, .subCaseEqual
	jp c, .subCaseTooLow

.subCaseTooHigh
	ld a, [wGuess]
	sub 1
	daa
	ld [wRangeHigh], a

	ld bc, PROMPT_X+((PROMPT_Y+5)*32)
	ld de, GuessTooHighMessage
	call PrintString

	jp .break

.subCaseTooLow
	ld a, [wGuess]
	add 1
	daa
	ld [wRangeLow], a

	ld bc, PROMPT_X+((PROMPT_Y+5)*32)
	ld de, GuessTooLowMessage
	call PrintString

	jp .break

.subCaseEqual
	jp GameOver

.caseDown
	ld a, [wGuess]
	dec a
	daa
	ld [wGuess], a
	jp .break

.caseUp
	ld a, [wGuess]
	inc a
	daa
	ld [wGuess], a
	jp .break

.caseLeft
	ld a, [wGuess]
	sub $10
	daa
	ld [wGuess], a
	jp .break

.caseRight
	ld a, [wGuess]
	add $10
	daa
	ld [wGuess], a
	jp .break

.break

	jp GameLoop

GameOver:
	ld a, [wGuessCount]
	ld bc, 8+(COUNT_Y*32)
	call PrintNumber

	ld bc, PROMPT_X+((PROMPT_Y+5)*32)
	ld de, GuessCorrectMessage
	call PrintString

:	call ReadJoypad
	ld a, [wJoypad]
	and %10000000 ; check for A
	jp z, :-

	jp EntryPoint

; Input: None
; Output: None
WaitVBlank:
	ld a, [rLY]
	cp 144
	jp c, WaitVBlank
	ret

; Input: None
; Output
ReadJoypad:
	ld a, [wJoypad]
	ld [wJoypadLast], a

	ld a, %00010000 ; Select button
	ldh [$FF00], a

	ldh a, [$FF00] ; Repeat reads
	ldh a, [$FF00]
	ldh a, [$FF00]
	ldh a, [$FF00]

	cpl
	and %00001111
	swap a
	ld b, a

	ld a, %00100000 ; Select D-pad
	ldh [$FF00], a

	ldh a, [$FF00] ; Repeat reads
	ldh a, [$FF00]
	ldh a, [$FF00]
	ldh a, [$FF00]

	cpl
	and %00001111
	or b
	ld [wJoypad], a

	ld a, %00110000 ; reset joypad
	ldh [$FF00], a

	ret


; Input
;   BC = tile id
;   DE = pointer to string
; Output: None
PrintString:
	ld hl, _SCRN0
	add hl, bc

.printChar
	ld a, [de]
	sub 32
	ret c ; char is not printable
	ld [hli], a
	inc de
	jp .printChar

; Input
;   A  = BCD value
;   BC = tile id
; Output: None
PrintNumber:
	ld hl, _SCRN0
	add hl, bc

	ld d, a
	swap a
	and %00001111

	or a
	jp z, .skip
	add $10
.skip
	ld [hli], a

	ld a, d
	and %00001111
	add $10
	ld [hli], a

	ret

; Input
;   A  = number of tile to clear
;   BC = tile id
ClearScreen:
	ld hl, _SCRN0
	add hl, bc

.loop
	or a
	ret z
	ld [hl], 0
	inc hl
	dec a
	jp .loop


SECTION "Variables", WRAM0

wJoypad:
	ds 1
wJoypadLast:
	ds 1
wAnswer:
	ds 1
wRangeLow:
	ds 1
wRangeHigh:
	ds 1
wGuess:
	ds 1

wGuessCount:
	ds 1

SECTION "Tile data", ROM0

Tiles:
	INCBIN "tiles.2bpp"
TilesEnd:

SECTION "Strings", ROM0

TitleMessage:
	DB "GUESS THE NUMBER", 0

StartMessage:
	DB ">start<", 0

Prompt1Message:
	DB "The secret is", 0

Prompt2Message:
	DB "between ", 0

Prompt3Message:
	DB " - ", 0

Prompt4Message:
	DB "Input: ", 0

Prompt5Message:
	DB "count: ", 0

GuessTooHighMessage:
	DB "guess too high!", 0

GuessTooLowMessage:
	DB "guess too low! ", 0

GuessCorrectMessage:
	DB "you win!       ", 0