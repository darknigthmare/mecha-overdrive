# Les ponts roulants du grand hangar · 2.28

Ouvrez **Hangar à pied** et restez face à la rampe du Hangar 08. Une caisse cerclée de turquoise monte à gauche du chef d’équipe. Le palan la transporte au-dessus du passage, l’engage sur le support à droite et la ramène sur le socle. En suivant les pointillés de l’allée, on retrouve le mécanisme devant les vaisseaux de Rook Calder, Iris Quell et Mara Vex. Les quatre stands travaillent avec un décalage d’un quart de cycle.

Pour mieux voir la traverse, reculez de quelques mètres dans l’allée ou passez en vue haute avec **V**. La partie haute du pont disparaît quand le pilote passe sous la rampe. Les quatre montants de chaque appui entourent les installations propres au port, du réacteur de Meridian aux réservoirs de Néréide. Les pieds, les éclairages et le balisage s’inscrivent dans les emprises déjà réservées aux stands.

## Un aller-retour en trente secondes

| Temps du pont | Manœuvre |
|---|---|
| 0 à 1 s | La caisse repose à 51 cm du sol. Le palan tient les brins en tension. |
| 1 à 4,75 s | Le tambour enroule le câble. La caisse atteint 3,11 m avant la translation. |
| 5 à 11 s | Le chariot parcourt 8,24 m sur la traverse. Le pont recule en même temps de 75 cm sur ses rails. |
| 11,25 à 12,65 s | La caisse se pose à 2,64 m sur le support suspendu. |
| 12,65 à 17,35 s | La charge repose au-dessus du plancher. |
| 17,35 à 30 s | Levage, traversée en sens inverse, descente puis repos sur le socle initial. |

Le [mécanisme](../godot/scripts/world/dock_hoist.gd) suit une horloge par stand. Le mouflage à quatre brins utilise deux poulies mobiles. Sur chaque poulie le treuil reprend deux fois la hauteur parcourue. Le chargement fait partie du décor. La livraison des pièces à la casse, les crédits et l’inventaire suivent leurs propres règles.

## Visibilité et options

- En **Équilibré** et **Ultra**, six surfaces par mécanisme séparent le support de réception, le pont, le chariot, le treuil, les brins et le berceau. Un seul projecteur mobile éclaire le chargement près du pilote.
- En **Éco** fixe ou avec les **animations réduites**, une seule surface regroupe le mécanisme au repos. Les appuis et les repères au sol partagent les matériaux du hall.
- En **Auto**, une baisse au palier Éco suspend le mouvement et coupe le projecteur. Le palan reprend ensuite sa course depuis la même position.
- Le plan, les commerces et les fiches du hangar suspendent le cycle. Les ponts éloignés, hors de la zone de visite ou masquant la rampe sont écartés du rendu.

## Contrôle

Le [test des ponts](../godot/tests/dock_industry_test.gd) vérifie les huit ports, la hauteur du chargement, la continuité des brins, la pose sur les deux supports, le retour au point initial, les pauses et la qualité. Le [test de déplacement](../godot/tests/dock_walk_test.gd) parcourt les 210 trajets entre les 15 points d’intérêt.
