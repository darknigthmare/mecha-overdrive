# Les pilotes en inspection · 2.30

Les six pilotes gardent leur apparence dans le hangar et derrière leur verrière. En inspection, le relief de la peau suit les orbites, les joues, les ailes du nez et le sillon des lèvres. Les paupières se referment sur la cornée. La coupe des deux pilotes humains mêle une base continue, des mèches et des fibres orientées. Le casque associe des coussinets mats, des bagues usinées et un témoin teinté aux couleurs de l’écurie.

## Caméra et radio

Le contrôleur de caméra transmet le nœud `Helmet/Headset` à `Face.inspection(head)` à l’ouverture puis à `Face.inspection(head, false)` à la fermeture. Le maillage détaillé est construit au premier usage et partagé entre les acteurs du même modèle. Le retour au pont restitue le maillage compact. Les têtes sous verrière ne changent jamais de niveau de détail avec cette commande.

Le matériau de chaque pilote possède deux paramètres indépendants. `speech` ouvre la mâchoire entre 0 et 1. `rounding` avance les lèvres et resserre les commissures, par exemple pour une voyelle arrondie. Au repos, le contrôleur remet les deux à zéro. Les formes sont pilotées par ces valeurs, sans analyse du signal sonore dans le matériau. Le mouvement réduit suspend aussi la respiration du visage, les clignements et les déplacements du regard.

## Contrôle

Les tests [des visages](../godot/tests/faces_test.gd), [de l’inspection](../godot/tests/facial_performance_test.gd), [de présence à bord](../godot/tests/pilot_presence_test.gd) et [du pont](../godot/tests/dock_ship_test.gd) couvrent les trois niveaux de détail. Vérifier également de trois quarts la jonction du menton et du cou, le bord des paupières, les commissures pendant les messages et la stabilité des mèches.
