# Les grilles de l’intérieur

Sur chacun des huit circuits, une grille orange ferme la corde d’un virage. **Alignez le centre du mécha entre les deux rangées de balises**, puis franchissez la grille avec le boost actif ou à la vitesse indiquée. Le pourcentage correspond à la vitesse de pointe du montage. Une commande de boost sans énergie ne suffit pas.

Le premier pilote à réussir le passage ouvre la voie pour tout le peloton jusqu’à la fin de la course. Les panneaux se détachent, les balises passent au vert et le signal indique « OUVERT ». Dès lors, même un rival à court d’énergie peut profiter de la brèche. Au tour suivant, on peut garder son boost pour la sortie. La grille revient au départ d’une nouvelle course.

Si vous arrivez trop lentement, restez sur la voie principale. Un impact contre la grille fermée fait perdre 28 % de la vitesse et dévie la machine vers la voie libre. La pénalité ne se répète pas pendant la déviation.

## Reconnaissance

Les distances sont arrondies au dixième de mètre. L’entrée indique la fraction du tour depuis la ligne de départ. Le gain correspond à la différence de longueur entre l’axe de la piste et la ligne matérialisée par les balises.

| Circuit | Passage | Entrée | Côté | Seuil sans boost | Axe | Corde | Gain |
|---|---|---:|---|---:|---:|---:|---:|
| Meridian | La trémie | 88 % | Droite | 82 % | 62 m | 55,4 m | 6,6 m |
| Vermillon | Le silo | 83,1 % | Droite | 84 % | 61 m | 54,8 m | 6,2 m |
| Khepri | La faille | 13 % | Gauche | 76 % | 52 m | 45,7 m | 6,3 m |
| Morrigan | Le sas fret | 10,4 % | Droite | 74 % | 72 m | 65,9 m | 6,1 m |
| Elysia | La serre | 15 % | Droite | 80 % | 65 m | 57,6 m | 7,4 m |
| Stratos | Le paratonnerre | 19 % | Gauche | 82 % | 52 m | 46,0 m | 6,0 m |
| Néréide | L’écluse | 21 % | Gauche | 78 % | 46 m | 40,9 m | 5,1 m |
| Caldeira IX | La cheminée | 39 % | Gauche | 86 % | 60 m | 53,0 m | 7,0 m |

Il faut franchir l’entrée et tenir la ligne. Quitter les balises interrompt le gain pour le reste du virage. Couper en milieu de courbe ne donne aucun avantage. Les pilotes prudents contournent l’obstacle intact. Les autres peuvent engager le boost si la réserve, la chaleur et l’état des moteurs le permettent.

## Simulation et relecture

Le [tracé](../godot/scripts/world/shortcut.gd) mesure la corde mètre par mètre sur la courbe 3D. Sur la partie balisée, la progression au classement suit le rapport entre les deux longueurs. La vitesse mécanique, les dégâts et le coût du boost continuent de relever du modèle de conduite. La cabine peut lire le même tracé par `briefing(track_id)`.

Les grilles sont actives en course rapide, Grand Prix et élimination. Le contre-la-montre et les contrats K-17 gardent leurs références. Les anciennes archives conservent leurs tracés. Les nouvelles archives de course utilisent la version de route 3 et mémorisent l’instant de la première ouverture dans `cut_at`. En revenant avant l’impact, on retrouve la grille intacte. L’option de mouvement réduit masque les fragments et conserve le changement de signal.

Pour vérifier les huit tracés, la conduite, l’ouverture partagée et la restauration des films, lancer depuis la racine du dépôt le [test des raccourcis](../godot/tests/shortcut_test.gd).

```sh
godot --headless --path godot --script res://tests/shortcut_test.gd
```
