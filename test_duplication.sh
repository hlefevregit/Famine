#!/bin/bash

# Nettoyer le répertoire de test
rm -rf /tmp/test
mkdir -p /tmp/test

# Copier un binaire de test
cp /bin/date /tmp/test/date

echo "=== Test 1: Vérifier que le fichier n'est pas encore infecté ==="
strings /tmp/test/date | grep -c "TESTOS" || echo "0 occurrences (OK)"

echo ""
echo "=== Test 2: Première infection ==="
./Famine
strings /tmp/test/date | grep -c "TESTOS"

echo ""
echo "=== Test 3: Deuxième exécution (ne devrait PAS réinfecter) ==="
./Famine
strings /tmp/test/date | grep -c "TESTOS"

echo ""
echo "=== Test 4: Troisième exécution (ne devrait PAS réinfecter) ==="
./Famine
strings /tmp/test/date | grep -c "TESTOS"

echo ""
echo "=== Résultat attendu: 1 occurrence après chaque test ==="
