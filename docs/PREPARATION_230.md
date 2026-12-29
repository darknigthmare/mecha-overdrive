# Préparer une course au stand

## Atelier

À l’ouverture de l’atelier, le bandeau inférieur donne accès à la flotte, à la locomotion, aux modules, à la peinture, aux évolutions, à la fiche, à la caméra et au banc d’essai. La commande **Mes plans** conserve les montages à comparer.

Sur un écran horizontal assez large, les six jauges en bas à gauche reprennent les indices de la fiche technique sur 100. Elles suivent la configuration en cours d’essai. Ouvrir un tiroir les masque pour laisser le mécha visible. Les indices restent accessibles dans **Fiche** sur les écrans plus petits.

L’éclairage frontal du plateau reste proche du blanc. Une lumière plus chaude détache les contours arrière de la machine. La rotation et le zoom agissent sur le modèle de course.

## Comptoir et casse

Chaque offre se compare à la pièce montée dans le même emplacement. Le zéro est au centre des traits. Un gain s’étend à droite, une perte à gauche. Les nombres signés indiquent les écarts de la pièce seule. L’atelier permet ensuite de vérifier les indices du montage complet.

- Pour parcourir le stock, utilisez **Précédent** et **Suivant**, les touches **Page précédente** et **Page suivante** ou les boutons d’épaule de la manette.
- À la casse, choisissez **Inspecter**, puis recentrez le capteur avant de demander l’achat.
- Pendant la confirmation, les raccourcis de changement de pièce sont bloqués. **Annuler** reçoit le focus par défaut. Le montage reste une opération distincte.

## Arrivée

Le bandeau des résultats regroupe rang, temps, record et récompense. Les légendes sous les trois machines suivent l’ordre des marches. En championnat, la commande sous le classement alterne entre les points et les écarts de la manche.

En contre-la-montre sur un circuit standard, le tracé et le profil d’altitude accompagnent le temps et les données de secteur disponibles. À l’arrivée, la distance correspond à la longueur officielle du circuit multipliée par le nombre de tours terminés. Sur plusieurs tours, la moyenne donne le temps total divisé par ce nombre. Pour revoir sa propre trajectoire, utilisez la rediffusion si elle est disponible. Les variantes et les spéciales conservent leurs données de chronométrage sans afficher le tracé standard.

## Vérification

Depuis la racine du dépôt, exécutez `godot --headless --path godot --script res://tests/pit_display_test.gd` pour contrôler l’affichage en grands caractères, les jauges, les boutons d’épaule, la protection de la confirmation et la page de chronométrage.
