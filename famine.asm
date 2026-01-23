;------------------------------------------------------------------------
;
;  ███████████   █████████   ██████   ██████ █████ ██████   █████ ██████████
; ░░███░░░░░░█  ███░░░░░███ ░░██████ ██████ ░░███ ░░██████ ░░███ ░░███░░░░░█
;  ░███   █ ░  ░███    ░███  ░███░█████░███  ░███  ░███░███ ░███  ░███  █ ░ 
;  ░███████    ░███████████  ░███░░███ ░███  ░███  ░███░░███░███  ░██████   
;  ░███░░░█    ░███░░░░░███  ░███ ░░░  ░███  ░███  ░███ ░░██████  ░███░░█   
;  ░███  ░     ░███    ░███  ░███      ░███  ░███  ░███  ░░█████  ░███ ░   █
;  █████       █████   █████ █████     █████ █████ █████  ░░█████ ██████████
; ░░░░░       ░░░░░   ░░░░░ ░░░░░     ░░░░░ ░░░░░ ░░░░░    ░░░░░ ░░░░░░░░░░ 
;
;            Famine version 1.0 (c)oded by hulefevr
;------------------------------------------------------------------------                                                               
 
                                                                                   

%include "syscalls.inc"

section .data

sig_msg db "Famine version 1.0 (c)oded by hulefevr", 0xA
sig_msg_len equ $ - sig_msg

infect_msg db "INFECT: ", 0xA
infect_msg_len equ $ - infect_msg

elf_msg     db "ELF64: ", 0
elf_msg_len equ $ - elf_msg

not_elf_msg     db "NOT ELF: ", 0
not_elf_msg_len equ $ - not_elf_msg


entry_prefix db "[entry] ", 0
entry_prefix_len equ $ - entry_prefix

hex_table db "0123456789ABCDEF"

bytes_msg db "Bytes read: ", 0xA
bytes_msg_len equ $ - bytes_msg

space db ' '

nl db 0xA

hello_msg db "Famine ELF injector", 0xA
hello_len equ $ - hello_msg

path1 db "/tmp/test", 0
path2 db "/tmp/test2", 0

open_err db "Error opening directory", 0xA
open_err_len equ $ - open_err

success_msg db "Directory opened successfully", 0xA
success_msg_len equ $ - success_msg

processing_msg db "Processing: ", 0
processing_msg_len equ $ - processing_msg


section .text
global _start

; ----------------------------------------
; ft_strlen0:
;   in  : rsi = pointer to 0-terminated string
;   out : rdx = length
; ----------------------------------------
ft_strlen0:
	xor rdx, rdx          ; len = 0
.len_loop:
	mov al, [rsi + rdx]
	cmp al, 0
	je .len_done
	inc rdx
	jmp .len_loop
.len_done:
	ret

; ----------------------------------------
; write(fd=rdi, buf=rsi, len=rdx)
; ----------------------------------------
ft_putstr:
	mov rax, SYS_write
	syscall
	ret

; ----------------------------------------
; ft_process_file(dir_path, name, name_len)
;   in : rdi = dir path (0-terminated)
;        rsi = file name
;        rdx = file name length
; ----------------------------------------
ft_process_file:
	push rbx
	push r12
	push r13

	; ---------------------------------
	; 1) Construire pathbuf = dir + "/" + name
	; ---------------------------------
	mov rbx, pathbuf      	; rbx = dest = pathbuf
	mov r12, rdi          	; r12 = src = dir_path


.copy_dir:
	mov al, [r12]         	; lire un octet de dir_path
	mov [rbx], al         	; le copier dans pathbuf
	inc rbx
	inc r12
	test al, al           	; si al == 0, fin de la string
	jnz .copy_dir

	; on vient d'écrire le '\0', on le remplace par '/'
	dec rbx
	mov byte [rbx], '/'
	inc rbx

	; copier le nom du fichier (rdx octets)
	mov rcx, rdx          	; rcx = name_len
	mov r12, rsi			; r12 = src = name
.copy_name:
	cmp rcx, 0
	je .after_name
	mov al, [r12]
	mov [rbx], al
	inc rbx
	inc r12
	dec rcx
	jmp .copy_name

.after_name:
	mov byte [rbx], 0		; ajouter '\0' à la fin

	; calculer strlen(pathbuf)
	mov rsi, pathbuf
	call ft_strlen0			; out : rdx = len
	mov r13, rdx			; sauvegarder la longueur dans r13


	; ---------------------------------
	; 2) openat(AT_FDCWD, pathbuf, O_RDONLY, 0)
	; ---------------------------------

	mov rax, SYS_openat
	mov rdi, -100          	; AT_FDCWD
	mov rsi, pathbuf
	mov rdx, O_RDWR
	mov r10, 0
	syscall

	cmp rax, 0             
	jl .return				; erreur, on quitte

	mov r12, rax          	; r12 = fd du fichier


	; ---------------------------------
    ; 3) read(fd, elf_hdr, 64)
    ; ---------------------------------
	mov rax, SYS_read
	mov rdi, r12    	 	; fd
	mov rsi, elf_hdr
	mov rdx, 64
	syscall

	cmp rax, 16
	jl .not_elf          	; moins de 16 octets lus => pas ELF


	; ---------------------------------
    ; 4) Vérifier la magie ELF + classe 64 bits
    ; ---------------------------------
	mov rsi, elf_hdr

	cmp byte [rsi + 0], 0x7F
	jne .not_elf
	cmp byte [rsi + 1], 'E'
	jne .not_elf
	cmp byte [rsi + 2], 'L'
	jne .not_elf
	cmp byte [rsi + 3], 'F'
	jne .not_elf

	; class == 2 => ELF64
	cmp byte [rsi + 4], 2    ; ELFCLASS64
	jne .not_elf


	    ; C'est un ELF64 ----------
    ; Debug: afficher "ELF64: path"
    mov rdi, 1
    mov rsi, elf_msg
    mov rdx, elf_msg_len
    call ft_putstr

    mov rdi, 1
    mov rsi, pathbuf
    mov rdx, r13              ; longueur du path
    call ft_putstr

    mov rdi, 1
    mov rsi, nl
    mov rdx, 1
    call ft_putstr

    ; ---------------------------------
    ; Vérifier si déjà infecté :
    ; lire les derniers sig_msg_len octets
    ; ---------------------------------

    ; lseek(fd, -sig_msg_len, SEEK_END)
    mov rax, SYS_lseek
    mov rdi, r12              ; fd
    mov rsi, -sig_msg_len     ; offset négatif
    mov rdx, SEEK_END         ; depuis la fin
    syscall

    ; si erreur (fichier trop petit, etc.) → on considère comme non infecté
    cmp rax, 0
    jl .do_infect

    ; read(fd, elf_hdr, sig_msg_len)
    mov rax, SYS_read
    mov rdi, r12
    mov rsi, elf_hdr
    mov rdx, sig_msg_len
    syscall

    ; si on lit moins que sig_msg_len → on considère comme non infecté
    cmp rax, sig_msg_len
    jne .do_infect

    ; comparer elf_hdr <-> sig_msg (sig_msg_len octets)
    mov rsi, elf_hdr          ; buffer lu
    mov rdi, sig_msg          ; signature de référence
    mov rcx, sig_msg_len

.compare_sig_loop:
    cmp rcx, 0
    je .already_infected      ; toutes les bytes matchent

    mov al, [rdi]
    mov bl, [rsi]
    cmp al, bl
    jne .do_infect            ; une différence → pas infecté

    inc rdi
    inc rsi
    dec rcx
    jmp .compare_sig_loop

.already_infected:
    ; Debug: on peut afficher "ALREADY: path" si tu veux
    ; mov rdi, 1
    ; mov rsi, already_msg
    ; mov rdx, already_msg_len
    ; call ft_putstr
    ;
    ; mov rdi, 1
    ; mov rsi, pathbuf
    ; mov rdx, r13
    ; call ft_putstr
    ;
    ; mov rdi, 1
    ; mov rsi, nl
    ; mov rdx, 1
    ; call ft_putstr

    jmp .close_fd

.do_infect:
    ; ---------------------------------
    ; Se placer à la fin du fichier : lseek(fd, 0, SEEK_END)
    ; (pas obligatoire car on est déjà en fin après le read, mais explicite)
    ; ---------------------------------
    mov rax, SYS_lseek
    mov rdi, r12          ; fd
    mov rsi, 0            ; offset = 0
    mov rdx, SEEK_END
    syscall

    ; ---------------------------------
    ; Écrire la signature
    ; ---------------------------------
    mov rax, SYS_write
    mov rdi, r12          ; fd
    mov rsi, sig_msg
    mov rdx, sig_msg_len
    syscall

    ; Debug : afficher "INFECT: path"
    mov rdi, 1
    mov rsi, infect_msg
    mov rdx, infect_msg_len
    call ft_putstr

    mov rdi, 1
    mov rsi, pathbuf
    mov rdx, r13
    call ft_putstr

    mov rdi, 1
    mov rsi, nl
    mov rdx, 1
    call ft_putstr

    jmp .close_fd

.not_elf:
	; Debug: afficher "NOT ELF: path"
	mov rdi, 1
	mov rsi, not_elf_msg
	mov rdx, not_elf_msg_len
	call ft_putstr

	mov rdi, 1
	mov rsi, pathbuf
	mov rdx, r13
	call ft_putstr

	mov rdi, 1
	mov rsi, nl
	mov rdx, 1
	call ft_putstr

.close_fd:
	; fermer le fd
	mov rax, SYS_close
	mov rdi, r12
	syscall

.return:
	pop r13
	pop r12
	pop rbx
	ret



; ----------------------------------------
; ft_process_dir(path)
;   in : rdi = pointer vers string path
; ----------------------------------------
ft_process_dir:
	push rbx
	push r12
	push r13
	push r14
	push r15

	mov r15, rdi				; r15 = path (pour ft_process_file)

	; rdi = path
	mov rsi, rdi        		; rsi = path (2e arg de openat)
	mov rax, SYS_openat
	mov rdi, -100      	     	; AT_FDCWD
	mov rdx, O_RDONLY          	; pas de O_DIRECTORY pour l'instant
	mov r10, 0
	syscall

	cmp rax, 0
	jl .error_open

	; succès : rax = fd du répertoire
	mov r12, rax                 ; sauvegarder le fd

	; afficher "Directory opened successfully"
	mov rdi, 1                   ; stdout
	mov rsi, success_msg
	mov rdx, success_msg_len
	call ft_putstr

.read_loop:
	; getdents64(fd, dirbuf, DIRBUF_SIZE)
	mov rax, SYS_getdents64
	mov rdi, r12                 ; fd
	mov rsi, dirbuf              ; buffer
	mov rdx, DIRBUF_SIZE
	syscall

	cmp rax, 0
	je .done_reading             ; 0 => fin du répertoire
	jl .error_open               ; <0 => erreur

	; rax = nb d'octets valides dans dirbuf
	mov r8, dirbuf               ; r8 = ptr courant (entry)
	lea r9, [dirbuf + rax]       ; r9 = end = dirbuf + rax

.entry_loop:
	cmp r8, r9
	jge .read_loop               ; si on a atteint la fin du buffer, relire

	; d_reclen est à offset 16 (2 octets)
	movzx ecx, word [r8 + 16]    ; rcx = d_reclen
	mov   r14, rcx               ; 🔥 sauver d_reclen dans r14

	; sécurité : si d_reclen == 0 => on stoppe la lecture
	test r14, r14
	jz .done_reading

	; d_name est à offset 19
	lea rsi, [r8 + 19]           ; rsi = &d_name

	; calculer strlen(d_name) -> rdx
	call ft_strlen0              ; out: rdx = len

	; ignorer les noms vides
	test rdx, rdx
	jz .next_entry

	; filtrer "." et ".."
	mov al, [rsi]                ; premier caractère
	cmp al, '.'
	jne .print_entry             ; pas '.', on affiche

	cmp rdx, 1
	je .next_entry               ; "." -> skip

	cmp byte [rsi + 1], '.'
	jne .print_entry             ; ".quelquechose" -> affiche
	cmp rdx, 2
	je .next_entry               ; ".." -> skip

.print_entry:
	; sauvegarder d_name et sa longueur
	mov rbx, rsi                 ; rbx = d_name
	mov r13, rdx                 ; r13 = len(d_name)

	; appeler ft_process_file(path, d_name, len)
	mov rdi, r15                 ; dir path
	mov rsi, rbx                 ; file name
	mov rdx, r13                 ; name length
	call ft_process_file
   
.next_entry:
	; passer à l'entrée suivante
	add r8, r14                  ; 🔥 ptr += d_reclen (sauvé)
	jmp .entry_loop

.done_reading:
	; fermer le fd
	mov rax, SYS_close
	mov rdi, r12
	syscall

	pop r15
	pop r14
	pop r13
	pop r12
	pop rbx
	ret

.error_open:
	mov rdi, 1
	mov rsi, open_err
	mov rdx, open_err_len
	call ft_putstr

	pop r15
	pop r14
	pop r13
	pop r12
	pop rbx
	EXIT 1


; ----------------------------------------
_start:
	; message de démarrage
	mov rdi, 1
	mov rsi, hello_msg
	mov rdx, hello_len
	call ft_putstr

	; traiter /tmp/test
	mov rdi, path1
	call ft_process_dir

	; traiter /tmp/test2
	mov rdi, path2
	call ft_process_dir

	mov rdi, 0


	EXIT 0



section .bss
dirbuf:		resb 4096 ; pour getdents64
pathbuf:	resb 512  ; pour /tmp/test/nomdefichier
elf_hdr:    resb 64   ; pour lire le début du fichier ELF