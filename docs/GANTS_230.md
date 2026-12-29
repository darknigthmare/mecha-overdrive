# Gants, appuis et gestes d’atelier · 2.30

## Voir les gestes en jeu

Dans l’inspection du pilote, lancer l’essai de la combinaison. Le pilote lève les avant-bras, fléchit les doigts puis tourne les poignets pour examiner la paume et le dos du gant. Avec le mouvement réduit, il conserve une pose d’examen fixe. Interrompre l’essai restitue la pose normale.

Dans le hangar, observer les mains des porteurs sur les rails de la caisse. Les mécaniciens ferment les doigts autour du manche. Le soudeur relâche l’index quand l’arc est coupé. Les opérateurs pointent la télémétrie et les tablettes. La semelle en appui reste à la même place dans le monde sur une portion rectiligne à vitesse constante.

## Construction

Les gants sont intégrés aux avant-bras du modèle Blender. Chaque doigt possède des anneaux de sommets de part et d’autre des articulations. Dans le maillage de proximité, la seconde composante UV multipliée par huit désigne la partie fixe (0), les quatre doigts (1 à 4) ou le pouce (5). Les mêmes codes sont réservés aux groupes de mouvement sur la silhouette distante.

Le shader `paddock_glove.gdshaderinc` applique trois flexions successives par doigt et deux rotations au pouce. Les normales suivent les mêmes rotations. Chaque main reçoit sa propre pression et le poignet tourne progressivement du bas de l’avant-bras jusqu’à la paume. Le pilote et les techniciens partagent ces calculs. Pour les techniciens assemblés en une surface, `paddock_kit.gd` conserve le numéro du doigt et `paddock_fabric.gdshader` ramène les sommets dans le repère du coude.

La matière de `paddock_textile.gdshaderinc` réemploie le tissu de l’atelier. Le tissage suit les pièces en mouvement. Le relief des fibres s’atténue avec la distance. La doublure nervurée, les garnitures en caoutchouc et les fermoirs usés ont des réponses distinctes à la lumière.

## Intégration

Appeler les gestes après `pose()`, qui rétablit les appuis et les angles de marche. Les mains sont numérotées à partir de la gauche du pilote, 0 puis 1.

- `inspect_hands(amount, t)` utilise une intensité de 0 à 1 et le temps de l’essai en secondes.
- `set_grip(index, amount, trigger)` ferme un gant. Une valeur négative de `trigger` libère l’index sans ouvrir les autres doigts.
- `grip_position(index)` donne le centre de prise dans le repère du pilote. `Grip.socket(side, pitch, bend)` donne le même point dans le repère de l’épaule pour un outil solidaire de la manche.
- `touch_panel(world_point, weight)` ajuste l’épaule et le coude gauches pour poser l’index tendu sur le point visé. La cible est limitée à la longueur du bras.

Les prises reposent sur des repères choisis pour chaque outil et des angles articulaires. Les doigts ne simulent pas la pression de contact physique. Les appuis sont calculés pour un sol plan. La silhouette des tribunes garde ses 488 triangles et ne simule pas chaque doigt.

## Contrôles

Le corps de proximité avant la tête compte 11 472 triangles. La caisse en ajoute 672. Sur les quatre vaisseaux de bord testés, la coque et son personnel occupent huit maillages et restent sous le plafond de 18 000 triangles.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/blender/paddock.py
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://tests/grasp_test.gd
godot --headless --path godot --script res://tests/anatomy_test.gd
godot --headless --path godot --script res://tests/paddock_population_test.gd
godot --headless --path godot --script res://tests/dock_ship_test.gd
```

Le test dédié vérifie les cinq groupes de sommets, l’indépendance des deux mains, la détente, l’orientation des poignets, le point de contact de l’index, le mode mouvement réduit et la prise des poignées sur 180 images. Il suit aussi le déplacement du pied d’appui et la hauteur de la pointe du pied libre pendant 180 images à chacune des trois allures.
