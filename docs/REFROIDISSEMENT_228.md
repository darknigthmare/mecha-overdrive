# Les volets de refroidissement · 2.28

Au garage, placez la caméra derrière le Raptor R2. Les deux grilles se trouvent au-dessus des feux de freinage, entre les échappements. Sur le banc d’essai, accélérez, relâchez les gaz puis freinez. Avec le boost, les volets s’ouvrent davantage et découvrent les canaux lumineux. Quand la température monte, ces canaux passent du cyan à l’orange. Après la coupure des gaz, le retour des volets est plus lent que leur ouverture.

En course, les deux côtés peuvent rester à des angles différents. Par exemple, si le propulseur gauche chauffe, les trois volets de gauche s’ouvrent pour le refroidir. Le radiateur de droite peut déjà se refermer. Il s’agit d’une indication visuelle de la température et des commandes existantes. Les performances du moteur, l’usure et les prix des réparations restent inchangés.

## Mécanique et rendu

Les dix familles ont chacune une assise adaptée au carénage. Chaque grille porte trois lames mobiles. Le modèle de proximité ajoute les axes, deux vérins et leurs biellettes. Le fourreau pivote autour de son support et la tige reste liée au pivot supérieur. À mi-course comme à pleine ouverture, les deux éléments coulissent sans changer de longueur.

| Niveau de détail | Triangles du radiateur | Rendu |
|---|---:|---|
| Proximité | 1 236 | Lames profilées, articulations, vérins et biellettes |
| Second niveau | 372 | Lames simplifiées et canaux thermiques |

Les deux grilles remplacent ensemble la pièce fixe `HeatVent` sur une seule surface. Le [module de montage](../godot/scripts/mecha/cooling_vanes.gd) réutilise la même géométrie par niveau de détail. Le [shader](../godot/scripts/mecha/cooling_vanes.gdshader) reçoit l’ouverture et la température des deux flancs. Le mouvement vient des commandes du mécha, sans horloge indépendante.

Dans la vue cockpit, les grilles sont masquées. Le mode Éco et le réglage de mouvements réduits laissent la mécanique au repos. La pause arrête le mouvement. Une recherche dans un film applique directement la position correspondant aux commandes et aux températures disponibles à l’instant demandé.

## Vérification

Le [test des volets](../godot/tests/cooling_vanes_test.gd) parcourt les dix châssis aux deux niveaux de détail. Il contrôle le dégagement des feux, les pivots, la réponse aux gaz et au freinage, les températures par flanc, le changement de caméra, la lecture à rebours et les réglages de confort.

```sh
godot --headless --path godot --script res://tests/cooling_vanes_test.gd
godot --headless --path godot --script res://tests/works_test.gd -- --all-mounts
```
