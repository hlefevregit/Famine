#!/bin/bash
# Script pour filtrer uniquement les lignes ELF64 du fichier out

grep -a "^ELF64:" out > elf_files.txt

echo "Fichiers ELF64 extraits dans elf_files.txt"
echo "Nombre de fichiers ELF64 trouvés: $(wc -l < elf_files.txt)"
