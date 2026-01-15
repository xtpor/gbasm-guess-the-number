
guess-number.gb: guess-number.o tiles.2bpp
	rgblink guess-number.o -o guess-number.gb
	rgblink guess-number.o -m guess-number.map
	rgbfix -v -p 0xFF guess-number.gb

guess-number.o: guess-number.asm
	rgbasm guess-number.asm -o guess-number.o

tiles.2bpp: tiles.png
	# rgbgfx tiles.png -o tiles.2bpp
	rgbgfx -o tiles.2bpp tiles.png