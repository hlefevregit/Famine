# Correction de la Récursion dans Famine

## Problème Initial

Le programme Famine ne parcourait pas correctement tous les fichiers de manière récursive dans `/tmp/test` et `/tmp/test2`. Seuls quelques fichiers dans les sous-répertoires profonds étaient traités, tandis que les fichiers à la racine et dans les premiers niveaux étaient ignorés.

### Symptômes Observés

```bash
# Avant la correction
./Famine
# Sortie:
# - Seulement 3-4 fichiers traités sur 11 au total
# - Les fichiers dans /tmp/test/ (racine) n'étaient pas détectés
# - Seuls les fichiers dans les sous-répertoires profonds apparaissaient
```

## Bugs Identifiés et Corrections

### Bug #1 : Valeur Incorrecte de `O_DIRECTORY`

**Fichier:** `syscalls.inc`

**Problème:**
```asm
%define O_DIRECTORY     0200000
```

NASM n'interprète pas `0200000` comme une valeur octale, mais comme une valeur décimale. La vraie valeur de `O_DIRECTORY` en Linux est `0x10000` (65536 en décimal).

**Correction:**
```asm
%define O_DIRECTORY     0x10000
```

**Impact:** Sans le bon flag `O_DIRECTORY`, l'appel système `openat()` échouait pour ouvrir les répertoires, empêchant la récursion de fonctionner correctement.

---

### Bug #2 : Buffer `dirbuf` Global Partagé

**Fichier:** `famine.asm`

**Problème:**

Le buffer `dirbuf` était défini dans la section `.bss` comme une variable globale :
```asm
section .bss
dirbuf:         resb 4096
```

Lorsque `ft_process_dir()` s'appelait récursivement pour traiter un sous-répertoire, voici ce qui se passait :

```
1. ft_process_dir("/tmp/test") commence
   - getdents64() lit les entrées dans dirbuf global
   - dirbuf contient: ["subdir1", "file1", "a", "ls", ...]
   - r8 = début de dirbuf
   - r9 = fin de dirbuf
   
2. Première entrée trouvée: "subdir1" (répertoire)
   - Appel récursif: ft_process_dir("/tmp/test/subdir1")
   
3. ft_process_dir("/tmp/test/subdir1") commence
   - getdents64() lit dans LE MÊME dirbuf global
   - dirbuf est ÉCRASÉ avec: ["subdir2", "file2", ...]
   - ⚠️ Les données du parent sont perdues !
   
4. Retour au parent ft_process_dir("/tmp/test")
   - r8 et r9 pointent toujours dans l'ancien dirbuf
   - Mais dirbuf contient maintenant les données de l'enfant
   - ❌ Les fichiers restants ("file1", "a", "ls"...) sont perdus
```

**Correction:**

Allocation d'un buffer LOCAL sur la pile pour chaque niveau de récursion :

```asm
ft_process_dir:
    push rbx
    push r8
    push r9
    push r12
    push r13
    push r14
    push r15

    ; Allouer un buffer LOCAL sur la pile (4096 octets)
    sub rsp, DIRBUF_SIZE
    mov r14, rsp            ; r14 = adresse du buffer local

    mov r15, rdi            ; r15 = chemin du répertoire courant
    
    ; ... code ...
    
.read_loop:
    mov rax, SYS_getdents64
    mov rdi, r12
    mov rsi, r14            ; Utiliser le buffer LOCAL (r14)
    mov rdx, DIRBUF_SIZE
    syscall
    
    mov r8, r14             ; r8 = début du buffer local
    lea r9, [r14 + rax]     ; r9 = fin du buffer local
```

À la sortie, le buffer est libéré :

```asm
.done_reading:
    mov rax, SYS_close
    mov rdi, r12
    syscall

    add rsp, DIRBUF_SIZE    ; Libérer le buffer local

    pop r15
    pop r14
    pop r13
    pop r12
    pop r9
    pop r8
    pop rbx
    ret
```

**Impact:** Maintenant, chaque niveau de récursion a son propre buffer indépendant. Les données ne sont plus écrasées.

---

### Bug #3 : Registres `r8` et `r9` Non Sauvegardés

**Problème:**

Les registres `r8` et `r9` sont utilisés comme pointeurs dans le buffer `dirbuf` :
- `r8` = pointeur courant dans le buffer
- `r9` = pointeur de fin du buffer

Lors d'un appel récursif à `ft_process_dir()`, ces registres n'étaient PAS sauvegardés. L'appel récursif les modifiait, et au retour, les valeurs étaient corrompues.

**Correction:**

Ajout de `r8` et `r9` dans les registres sauvegardés :

```asm
ft_process_dir:
    push rbx
    push r8         ; ← Ajouté
    push r9         ; ← Ajouté
    push r12
    push r13
    push r14
    push r15
    
    ; ... code ...
    
.done_reading:
    ; ... fermeture ...
    
    pop r15
    pop r14
    pop r13
    pop r12
    pop r9          ; ← Ajouté
    pop r8          ; ← Ajouté
    pop rbx
    ret
```

**Impact:** Les pointeurs de buffer sont maintenant préservés entre les itérations de la boucle de traitement des entrées.

---

### Bug #4 : Buffer `pathbuf` Global pour la Récursion

**Problème:**

Lors de la construction du chemin pour l'appel récursif, le code utilisait `pathbuf` (global) :

```asm
call build_child_path   ; pathbuf = "/tmp/test/subdir1"
mov rdi, pathbuf
call ft_process_dir     ; ⚠️ L'appel récursif va modifier pathbuf
```

Si l'appel récursif modifiait `pathbuf`, le chemin était corrompu.

**Correction:**

Copie du chemin sur la pile avant l'appel récursif :

```asm
.do_recurse_dir:
    ; Construire le chemin dans pathbuf global
    mov rdi, r15            ; dir path
    mov rsi, rbx            ; d_name
    mov rdx, r13            ; len(d_name)
    call build_child_path   ; pathbuf = "<dir>/<name>"

    ; Sauvegarder pathbuf sur la pile avant la récursion
    sub rsp, 512
    mov r11, rsp            ; r11 = adresse du buffer sur la pile
    mov rdi, rsp
    mov rsi, pathbuf
    mov rcx, 512
    rep movsb               ; Copier pathbuf vers la pile

    ; Récursion sur le sous-répertoire (le chemin est sur la pile à r11)
    mov rdi, r11
    call ft_process_dir

    ; Restaurer rsp (libérer le buffer)
    add rsp, 512
```

**Impact:** Chaque appel récursif a maintenant sa propre copie du chemin, indépendante des autres niveaux.

---

## État de la Pile par Niveau de Récursion

Voici la structure de la pile pour chaque appel à `ft_process_dir` :

```
┌─────────────────────────────────┐ ← rsp au début
│  Registres sauvegardés:         │
│  - rbx                          │
│  - r8                           │
│  - r9                           │
│  - r12                          │
│  - r13                          │
│  - r14                          │
│  - r15                          │
├─────────────────────────────────┤
│  Buffer dirbuf local (4096 B)   │ ← r14 pointe ici
│  - Entrées du répertoire        │
│  - Utilisé par getdents64()     │
├─────────────────────────────────┤
│  Buffers temporaires (512 B)    │
│  - Chemins des sous-répertoires │
│  - Créés dynamiquement          │
└─────────────────────────────────┘
```

---

## Flux de Traitement Récursif

### Exemple Concret

Parcours de `/tmp/test` contenant :
```
/tmp/test/
├── file1
├── a
├── subdir1/
│   ├── file2
│   └── subdir2/
│       └── file3
└── test_elf
```

**Exécution:**

```
1. ft_process_dir("/tmp/test")
   ├─ Buffer local #1 alloué (4096 octets)
   ├─ getdents64() → lit dans buffer #1
   ├─ Trouve "subdir1" (répertoire)
   │
   ├─ 2. ft_process_dir("/tmp/test/subdir1")  [RÉCURSION]
   │    ├─ Buffer local #2 alloué (4096 octets)
   │    ├─ getdents64() → lit dans buffer #2 (indépendant de #1)
   │    ├─ Trouve "subdir2" (répertoire)
   │    │
   │    ├─ 3. ft_process_dir("/tmp/test/subdir1/subdir2")  [RÉCURSION]
   │    │    ├─ Buffer local #3 alloué (4096 octets)
   │    │    ├─ getdents64() → lit dans buffer #3
   │    │    ├─ Trouve "file3" (fichier) → Traite file3
   │    │    └─ Retour (buffer #3 libéré)
   │    │
   │    ├─ Continue lecture buffer #2 (toujours intact ✓)
   │    ├─ Trouve "file2" (fichier) → Traite file2
   │    └─ Retour (buffer #2 libéré)
   │
   ├─ Continue lecture buffer #1 (toujours intact ✓)
   ├─ Trouve "file1" (fichier) → Traite file1
   ├─ Trouve "a" (fichier) → Traite a
   ├─ Trouve "test_elf" (fichier) → Traite test_elf
   └─ Fin (buffer #1 libéré)
```

---

## Résultat Final

### Avant la Correction
```bash
./Famine
# Sortie:
Directory opened successfully
Directory opened successfully
Directory opened successfully
NOT ELF: /tmp/test/subdir1/subdir2/file3
Directory opened successfully
Directory opened successfully
ELF64: /tmp/test2/autre/test_elf2
NOT ELF: /tmp/test2/autre/file5
Directory opened successfully
NOT ELF: /tmp/test2/autre/profond/file6

# ❌ Seulement 3 fichiers traités sur 11
```

### Après la Correction
```bash
./Famine
# Sortie:
Famine ELF injector
Directory opened successfully
Directory opened successfully
Directory opened successfully
NOT ELF: /tmp/test/subdir1/subdir2/file3
NOT ELF: /tmp/test/subdir1/file2
ELF64: /tmp/test/test_elf
NOT ELF: /tmp/test/file1
NOT ELF: /tmp/test/a
ELF64: /tmp/test/ls
ELF64: /tmp/test/root_elf
Directory opened successfully
Directory opened successfully
ELF64: /tmp/test2/autre/test_elf2
NOT ELF: /tmp/test2/autre/file5
Directory opened successfully
NOT ELF: /tmp/test2/autre/profond/file6
NOT ELF: /tmp/test2/file4

# ✓ Tous les 11 fichiers sont traités !
```

---

## Points Clés à Retenir

1. **Variables globales et récursion ne font pas bon ménage** : Les buffers globaux sont partagés entre tous les niveaux de récursion, causant des écrasements de données.

2. **Buffers locaux sur la pile** : Chaque appel récursif doit avoir ses propres buffers locaux alloués sur la pile.

3. **Sauvegarde des registres** : Tous les registres utilisés pour maintenir l'état d'une boucle doivent être sauvegardés avant un appel récursif et restaurés après.

4. **Flags systèmes** : Toujours vérifier que les constantes système (comme `O_DIRECTORY`) ont les bonnes valeurs. Les valeurs octales doivent être préfixées par `0o` ou converties en hexadécimal pour NASM.

---

## Code Final

Les modifications principales dans `ft_process_dir` :

```asm
ft_process_dir:
    ; Sauvegarder TOUS les registres nécessaires
    push rbx
    push r8         ; Pointeur buffer
    push r9         ; Fin buffer
    push r12        ; fd
    push r13        ; Longueur nom
    push r14        ; Buffer local
    push r15        ; Chemin dir

    ; Allouer buffer LOCAL pour getdents64
    sub rsp, DIRBUF_SIZE
    mov r14, rsp

    ; ... traitement ...

    ; Libérer et restaurer
    add rsp, DIRBUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop r9
    pop r8
    pop rbx
    ret
```

Cette approche garantit que chaque niveau de récursion est complètement indépendant et que les données ne sont jamais corrompues.
