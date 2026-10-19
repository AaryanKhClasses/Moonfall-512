BITS 16
ORG 0x7C00

start:
    cli
    xor ax, ax
    mov ds, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld

    mov ax, 0x0013 ; Set video mode to 320x200 256 colors
    int 0x10

    mov ax, 0xA000 ; Set segment for video memory
    mov es, ax

    mov di, 320 * 25 + 50 ; Stars
    mov byte [es:di], 7
    mov di, 320 * 38 + 250
    mov byte [es:di], 7
    mov di, 320 * 60 + 80
    mov byte [es:di], 7

    mov di, 320 * 170 + 110 ; Landing Platform
    mov cx, 100
    mov al, 15
    rep stosb

    mov word [ship_x], 158
    mov word [ship_y], 60
    mov word [vy], 0
    mov byte [ship_color], 14
    mov ah, 0 ; Save Initial BIOS Timer Tick
    int 0x1A
    mov [last_tick], dx
    call draw_ship

    game_loop:
        mov ah, 0
        int 0x1A
        cmp dx, [last_tick]
        je game_loop
        mov [last_tick], dx

        mov byte [ship_color], 0
        call draw_ship

        mov ah, 0x01 ; Check keyboard without blocking
        int 0x16
        jz physics

        xor ah, ah
        int 0x16

        cmp ah, 0x4B ; Left Arrow Key
        jne check_right
        cmp word [ship_x], 1
        jbe physics
        dec word [ship_x]
        jmp physics

        mov byte [ship_color], 0
        call draw_ship
        dec word [ship_x]
        mov byte [ship_color], 14
        call draw_ship
        jmp game_loop

        check_right:
            cmp ah, 0x4D
            jne check_up
            cmp word [ship_x], 316
            jae physics
            inc word [ship_x]
            jmp physics

        check_up:
            cmp ah, 0x48
            jne physics
            sub byte [vy], 2
            cmp byte [vy], -2
            jge physics
            mov byte [vy], -2

        physics:
            cmp byte [vy], 2
            jge move_ship
            inc byte [vy]

    move_ship:
        movsx ax, byte [vy]
        add [ship_y], ax
        cmp word [ship_y], 165
        jae landing_check
        mov byte [ship_color], 14
        call draw_ship
        jmp game_loop

    landing_check:
        cmp word [ship_x], 110
        jb crash
        cmp word [ship_x], 207
        ja crash

        cmp byte [vy], 0
        jl crash
        cmp byte [vy], 1
        jg crash

        mov word [ship_y], 165
        mov byte [ship_color], 10
        call draw_ship
        jmp finished

    crash:
        mov byte [ship_color], 4
        call draw_ship
    
    finished:
        cli
        .stop:
            hlt
            jmp .stop

draw_ship:
    mov ax, [ship_y]
    mov bx, 320
    mul bx
    add ax, [ship_x]
    mov di, ax
    mov cx, 5

    .draw_row:
        mov al, [ship_color]
        mov byte [es:di], al
        mov byte [es:di + 1], al
        mov byte [es:di + 2], al
        add di, 320
        loop .draw_row
        ret

ship_x dw 158
ship_y dw 60
last_tick dw 0
vy db 0
ship_color db 14

times 510 - ($ - $$) db 0
dw 0xAA55
