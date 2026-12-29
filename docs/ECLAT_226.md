# Éclat des circuits · MECHA OVERDRIVE 2.26.0

## Un tour de démonstration

Choisissez **Options → Qualité 3D → Ultra** pour découvrir les effets les plus coûteux. Laissez **Auto** pour la conduite régulière. Les réglages de confort et les ombres restent indépendants.

| Étape | Trajet | À observer |
|---|---|---|
| 01 · Box | Hangar à pied → Plan → Championnat → Écuries | Choisissez le box de Rook. Tournez autour de la machine. Le rail de lumière se déplace sur la peinture et les employés changent d’appui. |
| 02 · Départ | Après les qualifications → Vestiaires et grille | Rejoignez le plateau jaune. Après la fermeture du cockpit, démarrez. La lumière pénètre sous le rideau et suit son ouverture. Regardez les ombres des vérins. |
| 03 · Néréide | Au port de Néréide → Ville → Circuit → Galerie | Faites le trajet à pied de jour, puis de nuit. Repérez les bandes sous la galerie et retrouvez-les sur la chaussée mouillée pendant les trois tours. |
| 04 · Glissières | Circuit urbain → Prendre le départ | Un contact assez fort fait sauter une plaque. Revenez au même endroit à pied après l’arrivée. Sur les avenues, les marques restent jusqu’au départ du quartier ou à la prochaine grille. |
| 05 · Terres libres | Explorez Nacre, puis Ione | Visez l’eau au niveau d’un gué, puis changez de direction près d’une bifurcation. Les caps des deux routes sont préparés. Sur Ione, le sel s’éclaircit en séchant sur la machine. |
| 06 · Retour | Arrivée en championnat → Retour au box | Regardez la ligne de poussière sur le bas de caisse pendant le lavage. Les rayures restent en place. Le coût des réparations ne dépend pas des dépôts. |

## Les dix chantiers

| N° | Réalisation | Vérification |
|---|---|---|
| 1 | Ciel réfléchi du port, ambiance colorée par zone, reflets locaux des structures en Ultra. Plateau mat éclairé par les balises. Ponts de maintenance, contreventements, postes de diagnostic et conduites autour des boxes. | [Éclairage](../godot/tests/radiance_test.gd) |
| 2 | Cartes de normales, occlusion, rugosité et métal. Relief des joints et du vernis au premier plan sur les dix familles. | [Armures](ARMURES_226.md) |
| 3 | Appuis articulés, contact des semelles, stabilisation des patins, suivi des plateformes et suspension en vol. | [Appuis](APPUIS_226.md) |
| 4 | Poussière, cendres, neige, humidité et sel selon la machine et la surface. Rinçage au gué, au quai ou au box. | [Matériaux](../godot/tests/armor_finish_test.gd) |
| 5 | Dix pièces modulaires originales, marche articulée et gestes de travail. Deux tribunes de 126 et 64 places. | [Pilotes](PILOTES_226.md) |
| 6 | Halos lumineux sur les niveaux réduits de l’image, jets avec lumière locale et air déformé en Ultra. Adaptation à la galerie et aux abris des Terres. | [Scène](../godot/scripts/visual/scene_light.gd) |
| 7 | Chaussées réfléchissantes à Néréide et Stratos. Sur Nacre, une caméra de réflexion limitée à 320 × 180 pixels suit la vue, y compris en studio photo. | [Miroir](../godot/scripts/visual/coast_reflection.gd) |
| 8 | Plaques amovibles, débris réutilisés, remise en état des barrières et marques sur l’avenue. Les temps et les collisions utilisent toujours le rail fixe. | [Contacts](../godot/tests/footing_test.gd) |
| 9 | Cinq historiques indépendants pour le garage, la marche, la course urbaine, la Ligue et les Terres. Le garage synchronise aussi sa vue secondaire. | [Qualité](../godot/scripts/visual/render_quality.gd) |
| 10 | Chargement local des petits reliefs des six biomes. La file suit le cap, la vitesse, les embranchements et les demi-tours. La surface physique, la prairie et les grands repères restent disponibles. | [Secteurs](../godot/tests/frontier_stream_test.gd) |

## Régler le rendu

| Mode | Définition 3D | Effets et limites |
|---|---|---|
| Éco | 70 % | Ciel et sol permanents. Ni caméra de réflexion, ni distorsion, ni surcouche de petits reliefs. |
| Équilibré | 85 % | Éclairage de boost et halos. Jusqu’à 12 secteurs demandés et 16 en cache. |
| Ultra | 100 % | Sonde des structures, mirage des jets et miroir côtier sous conditions. Jusqu’à 19 secteurs demandés et 24 en cache. |
| Auto | Variable | Réglage initial Équilibré sur le Web et les appareils mobiles, Ultra sur PC natif. Le jeu retrouve le dernier palier adapté à l’activité. |

En Auto, quatre fenêtres consécutives de 0,5 s sous 36 images/s réduisent le palier. Six secondes au-dessus de 52 images/s permettent de remonter d’un cran. Les premières images de transition, les pauses et les interruptions de plus de 0,5 s sont écartées. Le tableau de bord reste en pleine définition. En développement, appeler `_render_quality.stats("urban")` depuis le contrôleur pour obtenir la médiane et le 95e centile des 240 derniers temps d’image de cette activité en millisecondes. Les autres clés sont `walk`, `garage`, `league` et `frontier`.

Le miroir de Nacre ne s’active qu’à proximité de l’eau, avec un angle de vue adapté. Les objets fins et les balises lumineuses sont filtrés. La projection utilise la pose de la dernière capture et se fond dans le panorama au bord du cadre. Un ralentissement prolongé le suspend pendant six secondes, même en Ultra. Le terrain n’est jamais renvoyé vers sa propre texture. Le chargement complémentaire construit au plus deux secteurs de 72 m par image et contrôle le budget de 800 µs entre secteurs. Une construction individuelle peut dépasser ce délai. Les secteurs froids sont évincés en premier.

### PC avec Godot 4.7.2 et Vulkan

Depuis le dépôt, lancer `LANCER_ULTRA.bat` sous Windows ou `./LANCER_ULTRA.sh` sous Linux. Les scripts acceptent le chemin de Godot dans la variable `GODOT`. Ils importent les ressources au premier lancement et demandent le moteur Forward+. Sélectionner Ultra dans les options pour conserver ce palier. Le profil ajoute l’occlusion ambiante et l’éclairage indirect calculés dans l’image, les réflexions d’écran en intérieur et en ville et un brouillard volumétrique léger dans les scènes compatibles. Les réglages enregistrés restent prioritaires. Le jeu autonome et les lanceurs habituels conservent le moteur WebGL 2.

### Limites

L’éclairage indirect du navigateur utilise des couleurs locales et des sondes. Les reflets des chaussées sont des approximations des sources lumineuses et du pilote. Le miroir complet est réservé aux étendues planes de Nacre. Le découpage local concerne le décor rapproché. Les six cartes conservent leurs dimensions et leurs tracés. Les dépôts sont rejoués dans la rediffusion immédiate, puis supprimés quand la session est libérée. Les anciennes archives gardent leur format et la restitution des ruptures de glissières reste interne au circuit urbain.
