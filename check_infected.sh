#!/bin/bash
# Script pour vérifier quels fichiers ELF64 contiennent la signature "hulefevr"

echo "Vérification des fichiers infectés..."
echo ""

infected_count=0
total_count=0

while IFS= read -r line; do
    # Extraire le chemin après "ELF64: "
    filepath="${line#ELF64: }"
    
    # Supprimer les espaces en début/fin
    filepath=$(echo "$filepath" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    ((total_count++))
    
    # Vérifier si le fichier contient "hulefevr"
    result=$(strings "$filepath" 2>/dev/null | grep "hulefevr")
    if [ -n "$result" ]; then
        echo "[INFECTED] $filepath"
        echo "  → $result"
        ((infected_count++))
    fi
done < elf_files.txt

echo ""
echo "============================================"
echo "Total de fichiers ELF64: $total_count"
echo "Fichiers infectés: $infected_count"
echo "Fichiers non infectés: $((total_count - infected_count))"
echo "============================================"
