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

    mov ax, 0x0013
    int 0x10
    mov ax, 0xA000
    mov es, ax

    mov di, 320 * 25 + 50
    mov byte [es:di], 7
    mov di, 320 * 38 + 250
    mov byte [es:di], 7
    mov di, 320 * 60 + 80
    mov byte [es:di], 7

    call draw_platform
    call new_start
    call draw_start_pad

    mov ah, 0
    int 0x1A
    mov [last_tick], dx
    call draw_ship
    call draw_fuel
    call draw_speed

    game_loop:
        mov ah, 0x01
        int 0x16
        jz timer_check

        xor ah, ah
        int 0x16

        cmp ah, 0x4B
        jne check_right
        cmp word [ship_x], 1
        jbe timer_check

        mov byte [ship_color], 0
        call draw_ship
        dec word [ship_x]
        jmp horizontal_redraw

        check_right:
            cmp ah, 0x4D
            jne check_up
            cmp word [ship_x], 316
            jae timer_check
            mov byte [ship_color], 0
            call draw_ship
            inc word [ship_x]

        horizontal_redraw:
            mov byte [ship_color], 14
            call draw_ship
            jmp timer_check

        check_up:
            cmp ah, 0x48
            jne timer_check
            mov byte [thrust_ticks], 3

        timer_check:
            mov ah, 0
            int 0x1A
            cmp dx, [last_tick]
            je game_loop
            mov [last_tick], dx

            cmp byte [thrust_ticks], 0
            je apply_gravity
            dec byte [thrust_ticks]

            cmp byte [fuel], 0
            je apply_gravity

            cmp byte [vy], -4
            jle move_ship
            dec byte [fuel]
            call draw_fuel
            dec byte [vy]
            jmp move_ship

        apply_gravity:
            cmp byte [vy], 2
            jge move_ship
            inc byte [vy]

    move_ship:
        mov byte [ship_color], 0
        call draw_ship
        movsx ax, byte [vy]
        add [ship_y], ax
        call draw_speed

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
        mov ah, 0x01
        int 0x16
        jz finished

        xor ah, ah
        int 0x16
        cmp ah, 0x13
        jne finished

    restart:
        mov byte [ship_color], 0
        call draw_ship
        call erase_start_pad
        mov word [ship_y], 60
        mov word [ship_x], 158

        mov byte [vy], 0
        mov byte [thrust_ticks], 0
        mov byte [fuel], 100

        call new_start
        call draw_start_pad
        call draw_platform

        mov ah, 0
        int 0x1A
        mov [last_tick], dx

        mov byte [ship_color], 14
        call draw_ship
        call draw_fuel
        call draw_speed
        jmp game_loop

new_start:
    mov ah, 0
    int 0x1A
    mov al, dl
    and al, 63
    add al, 60
    mov [start_x], al
    mov al, dh
    and al, 31
    add al, 40
    mov [start_y], al

    xor ax, ax
    mov al, [start_x]
    add ax, 48
    mov [ship_x], ax
    xor ax, ax
    mov al, [start_y]
    sub ax, 5
    mov [ship_y], ax
    ret

draw_start_pad:
    mov di, 320
    xor ax, ax
    mov al, [start_y]
    mul di
    mov di, ax
    xor ax, ax
    mov al, [start_x]
    add di, ax
    mov cx, 100
    mov al, 150
    rep stosb
    ret

erase_start_pad:
    mov di, 320
    xor ax, ax
    mov al, [start_y]
    mul di
    mov di, ax
    xor ax, ax
    mov al, [start_x]
    add di, ax
    mov cx, 100
    xor al, al
    rep stosb
    ret

draw_platform:
    mov di, 320 * 170 + 110
    mov cx, 100
    mov al, 150
    rep stosb
    ret

draw_ship:
    mov ax, [ship_y]
    mov bx, 320
    mul bx
    add ax, [ship_x]
    mov di, ax
    mov cx, 5
    mov al, [ship_color]

    .draw_row:
        stosb
        stosb
        stosb
        add di, 317
        loop .draw_row
        ret

draw_fuel:
    mov di, 320 * 190 + 135
    mov cx, 50
    mov al, 8
    rep stosb

    mov cl, [fuel]
    shr cl, 1
    xor ch, ch
    mov di, 320 * 190 + 135
    mov al, 10
    rep stosb
    ret

draw_speed:
    mov di, 320 * 185 + 155
    mov cx, 7
    mov al, 8
    rep stosb
    mov di, 320 * 185 + 155
    mov al, [vy]
    add al, 4
    xor ah, ah
    add di, ax
    mov al, 14
    stosb
    ret

ship_x dw 158
ship_y dw 60
last_tick dw 0
thrust_ticks db 0
vy db 0
ship_color db 14
fuel db 100
start_x db 60
start_y db 40

%assign CODE_SIZE ($ - $$)
%warning Code and data size before padding: %+ CODE_SIZE
times 510 - ($ - $$) db 0
dw 0xAA55
