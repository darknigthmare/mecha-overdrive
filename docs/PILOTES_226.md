# Pilotes, atelier et tribunes · 2.26

## Ce que l’on voit

Dans le hangar, le pilote porte un harnais à boucles, des épaulières, des gants à doigts séparés, un bloc dorsal à ailettes, des genouillères et des semelles renforcées. Le choix de combinaison et la peinture de la machine déterminent les couleurs. Les six portraits conservent leurs traits, leur regard et leurs animations. Le garage et le podium réutilisent les mêmes pièces avec leurs accessoires de tenue et leurs outils.

Au travail, le personnage prend appui d’une main et étend l’autre, puis inverse le geste. Le regard descend vers le poste. Un bras équipé garde la paume sur la poignée de la torche, de la clé ou de la tablette. Les porteurs tiennent leur caisse à deux mains. Pendant la marche, le genou se plie pendant le retour de la jambe. La cheville compense l’inclinaison du tibia et le bassin descend pour garder la semelle d’appui horizontale. Le calcul suppose un sol plat.

Les tribunes nord comptent 126 spectateurs. Les 64 de la tribune sud arrivent avec les gradins du circuit urbain. Les spectateurs se balancent et lèvent un ou deux bras. Les rangs les plus proches du véhicule suivi réagissent davantage, y compris pendant une démonstration. En mouvement réduit, les gestes d’ambiance et la foule restent immobiles. Les déplacements indispensables restent lisibles.

## Coût et distances

Le tableau décrit le palier standard. Le réglage économique déplace le fondu entre 13 et 24 m. Le palier supérieur le place entre 23 et 34 m. Lors d’un changement automatique de qualité, les seuils se déplacent de 10 m par seconde. Les spectateurs gardent leur place.

| Situation | Représentation |
| --- | --- |
| À moins de 18 m en ville | Corps articulé, visage et accessoires |
| Entre 18 et 29 m | Masques opaques complémentaires pour passer du personnage détaillé à sa silhouette |
| À partir de 29 m | Silhouette de 496 triangles, animée dans le shader, avec la caisse et l’ombre de contact séparées |
| Tribune nord ou sud | Un MultiMesh par tribune, avec un maillage partagé et des paramètres par siège |

La distance part du pilote à pied et de la caméra en course. Le personnage reste présent quand il franchit 30 m. Un bâtiment masqué emporte avec lui son occupant. Le changement de détail conserve la phase du pas et les teintes. Le visage lointain est simplifié. Pendant le fondu, un léger grain peut apparaître autour des silhouettes.

Le fichier [crew.glb](../godot/assets/paddock/crew.glb) contient dix maillages originaux. Les deux côtés du corps partagent les mêmes pièces. Les tenues statiques réunissent les éléments en une surface et conservent en mémoire les données nécessaires aux changements de couleur. Les coordonnées UV identifient la finition du matériau et les groupes articulés du modèle lointain. Le shader utilise l’horloge de la scène, sans traitement individuel des 190 spectateurs.

## Reproduction et contrôle

Le jeu charge le fichier GLB livré dans le dépôt. Blender sert uniquement à modifier la forme des pièces. La source est [paddock.py](../tools/blender/paddock.py). Depuis la racine du dépôt, ces commandes régénèrent le modèle, importent les ressources et lancent le test ciblé.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/blender/paddock.py
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://tests/paddock_population_test.gd
```

Le modèle a été produit avec Blender 4.3.2 et testé sous Godot 4.7.2. Le test vérifie les shaders, la prise des outils, les semelles sur 64 pas de simulation, le fondu sur 51 distances, la caisse, le partage du maillage des tribunes et le réglage de mouvement réduit.

Pour le contrôle visuel, approcher un porteur dans une rue puis repartir vers l’entrée du hangar. Depuis les gradins, suivre le véhicule en tête d’un sprint, puis lancer un circuit urbain et comparer les deux vues au passage devant les tribunes. Répéter ce passage avec le mouvement réduit.
