all:
	nasm -f bin moonfall.asm -o moonfall.bin
	qemu-system-i386 -drive file=moonfall.bin,format=raw,if=floppy -boot order=a
