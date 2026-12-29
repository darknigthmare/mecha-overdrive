# Pilotes et mécaniciens · 2.29

Dans le hangar, observer le pilote de face puis de profil, d’abord à l’arrêt et ensuite en marche. La cage thoracique s’élargit au-dessus de la taille. La sangle du harnais suit le torse jusqu’aux épaules. Le col suit la respiration, les bras accompagnent la foulée et le talon se lève au passage de la jambe libre. Les porteurs prennent leur caisse à deux mains.

## Une combinaison pour plusieurs scènes

Le modèle original de `tools/blender/paddock.py` est construit en mètres, par sections successives. Les pivots des épaules sont espacés de 44,2 cm et les hanches de 20,4 cm. Le cou est engagé dans la tête séparée. Les bottes ont une semelle, un talon et un bout renforcé. Chaque gant comprend quatre doigts repliés et un pouce. La prise est sculptée et le poignet suit l’avant-bras. Les doigts ne sont pas animés individuellement.

Les seize maillages de `crew.glb` ont chacun une seule surface. Les coordonnées UV identifient la matière et le groupe d’animation. Le rendu de proximité ajoute le grain du tissu et les bandes des quatre tenues en coordonnées locales. Le podium et les postes de travail réemploient les pièces de la combinaison avec leurs propres couleurs et poses.

| Élément | Triangles dans le GLB |
| --- | ---: |
| Buste et protection dorsale | 4 676 |
| Deux bras et gants | 3 392 |
| Deux jambes et bottes | 3 336 |
| Corps complet avant ajout de la tête | 11 404 |
| Corps intermédiaire des mécaniciens de bord avant ajout de la tête | 4 890 |
| Caisse facultative | 480 |
| Silhouette distante entière, tête comprise | 488 |

Les ingénieurs qui travaillent à bord des quatre vaisseaux portent les sept pièces intermédiaires produites par Blender. Leur tête utilise le maillage compact avec les proportions du personnage à pied. Leurs manches et leurs outils restent animés. Le vaisseau et le technicien réunis demandent huit maillages et entre 12 620 et 14 372 triangles selon le quai, sous le plafond de 18 000.

En ville, les deux niveaux de détail se relaient entre 18 et 29 mètres par tramage complémentaire. Les gradins utilisent la silhouette distante pour 190 personnes réparties en deux groupes d’instances. Les mouvements de foule sont calculés dans le shader. Ces chiffres décrivent la géométrie et ne mesurent pas la fréquence d’affichage.

## Vérification

Depuis la racine du dépôt, régénérer le modèle avec Blender si le générateur a changé, puis importer et tester dans Godot.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/blender/paddock.py
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://tests/anatomy_test.gd
godot --headless --path godot --script res://tests/paddock_population_test.gd
```

Le test d’anatomie contrôle les proportions, les canaux UV, le budget de triangles et la pose des quatre tenues. Il échantillonne 120 images par allure à 1,6, 4,8 et 7,3 m/s, vérifie la hauteur et l’orientation du pied d’appui, la montée du pied libre et le raccord tête-col. Il vérifie aussi la prise des poignées et l’immobilité du buste au repos avec le mouvement réduit.
