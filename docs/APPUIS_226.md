# Appuis et glissières · 2.26

## À essayer

1. Prenez un bipède à jambes mécaniques dans la Fonderie. Suivez la voie de gauche au pont. Dans le ralenti, regardez la semelle quand elle se pose, le genou quand la caisse s’abaisse, puis l’ombre au moment de la levée. Relancez sur la voie basse pour comparer.
2. En exploration, montez sur une voie magnétique avec un quadrupède puis passez sous le même tablier. Faites ensuite un saut. La machine replie les pattes dès le décollage et les déploie à la réception. Avec des patins, la garde et la lumière réfléchie varient de chaque côté.
3. En ville, touchez une glissière dans la ligne droite devant la grille. La plaque colorée quitte son support et les attaches partent le long du rail. Au passage suivant, cherchez le support sombre. Le panneau se remet en place à l’arrivée, avant que la chaussée ne redescende. À pied, retrouvez les rayures et les éclats de peinture sur le bord de l’avenue. Les chocs sur le viaduc ne laissent rien en suspension.

## Fonctionnement

Les appuis ne modifient ni les commandes, ni l’adhérence, ni les temps. Chaque semelle utilise trois points de la surface empruntée, espacés de 32 cm dans le repère du mécha. En Ligue, les sondes conservent la branche du pilote au-dessus des séparateurs. Dans les Terres, seul le tablier engagé s’ajoute à la hauteur du terrain. En ville, les sondes suivent la courbe de la rue et tiennent compte de la taille réduite des véhicules.

La pente locale détermine le roulis et le tangage. Les segments de jambe se rejoignent sur un genou calculé par triangulation, avec une correction maximale de 32 cm. Les vérins absorbent l’extension restante. Un appui posé peut rester fixe dans la limite de 20 cm de déplacement. Au-delà, la foulée reprend pour éviter d’étirer la jambe à grande vitesse ou pendant un déplacement dans le film. L’ombre s’élargit et s’efface à la levée. Elle disparaît en vol et en vue intérieure. Le calcul rapproché se coupe au-delà de 65 m pour les machines dont la pose est adaptée à la distance.

Chaque course urbaine dispose de 72 plaques par côté. Seuls les contacts de glissière validés par la simulation peuvent en détacher, y compris pour les concurrents. Un choc entre deux pilotes laisse le rail intact. Un lot de 24 fragments couvre au plus six impacts simultanés pendant 0,61 s chacun. En mouvement réduit, les plaques changent d’état sans projection. Les marques des avenues restent dans le quartier jusqu’à la grille suivante ou au départ du quartier.

La course mémorise la distance, le côté, l’instant et la graine de chaque première rupture. La fonction de relecture de ces événements reconstruit les panneaux et les trajectoires à une date donnée. Le circuit urbain ne dispose pas d’un lecteur de films enregistré. Les marques restent locales à la visite en cours.

## Vérification

Depuis la racine du dépôt, avec Godot 4.7.2, exécuter `godot --headless --path godot --script res://tests/footing_test.gd`. Le test mesure les appuis de 2 à 12 pattes, les deux voies du pont, les passages au sol et en hauteur dans les six régions, les rues en pente, la réserve de fragments, les marques et la relecture. Deux simulations urbaines reçoivent les mêmes commandes avec et sans mobilier. Le chrono, le classement et le nombre de contacts doivent être identiques.

Les tests `ground_response_test.gd`, `mecha_animation_test.gd` et `town_circuit_test.gd` complètent la vérification. Pour juger la lisibilité des ombres et du virage suivant, refaire les trois essais en vue extérieure sur la machine cible.
