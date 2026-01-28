;-------------------------------- syscalls.inc -------------------------------;
;
;    ▄████████    ▄████████   ▄▄▄▄███▄▄▄▄    ▄█  ███▄▄▄▄      ▄████████ 
;   ███    ███   ███    ███ ▄██▀▀▀███▀▀▀██▄ ███  ███▀▀▀██▄   ███    ███ 
;   ███    █▀    ███    ███ ███   ███   ███ ███▌ ███   ███   ███    █▀  
;  ▄███▄▄▄       ███    ███ ███   ███   ███ ███▌ ███   ███  ▄███▄▄▄     
; ▀▀███▀▀▀     ▀███████████ ███   ███   ███ ███▌ ███   ███ ▀▀███▀▀▀     
;   ███          ███    ███ ███   ███   ███ ███  ███   ███   ███    █▄  
;   ███          ███    ███ ███   ███   ███ ███  ███   ███   ███    ███ 
;   ███          ███    █▀   ▀█   ███   █▀  █▀    ▀█   █▀    ██████████ 
;
;    Famine version 1.0 (c)oded by hulefevr
;------------------------------------------------------------------------------;                        

; Syscall numbers for x86-64 Linux

%define SYS_read        0
%define SYS_write       1
%define SYS_openat      257
%define SYS_close       3
%define SYS_stat        4
%define SYS_lseek       8
%define SYS_mmap        9
%define SYS_munmap      11
%define SYS_getdents64  217
%define SYS_exit        60

%define O_RDONLY        0
%define O_WRONLY        1
%define O_RDWR          2
%define O_APPEND        1024
%define O_DIRECTORY     0x10000
%define DIRBUF_SIZE     4096


%define SEEK_SET        0
%define SEEK_CUR        1
%define SEEK_END        2

; ELF Program Header constants
%define PT_LOAD         1
%define PF_X            1
%define PF_W            2
%define PF_R            4
%define PHDR_SIZE       56      ; Taille d'un Elf64_Phdr

%macro SYSCALL 0
    syscall
%endmacro

%macro EXIT 1
    mov rax, SYS_exit
    mov rdi, %1
    syscall
%endmacro