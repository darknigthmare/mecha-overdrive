# Provenance des assets

## Corps étrangers · 2.31.0

Les deux planches de portraits, [Au sol](../godot/assets/stand/terrestres.webp) et [En suspension](../godot/assets/stand/pelagiques.webp), ont été générées avec OpenAI pour ce jeu puis converties en WebP. Chaque planche contient six illustrations sur une grille de trois colonnes par deux lignes. Le [guide](guide-circuit-zero.html#pilotes231) utilise les copies identiques sous `media/stand/`.

Les maillages animés, les matériaux et les poses sont construits dans Godot par les scripts [de sculpture](../godot/scripts/visual/xeno_sculpt.gd), [au sol](../godot/scripts/visual/xeno_terrestrial.gd) et [en suspension](../godot/scripts/visual/xeno_pelagic.gd). Les portraits restent des illustrations fixes. Les quatorze fichiers JPEG du registre proviennent du rendu WebGL du jeu, dont deux prises de vue de Miiri dans le fichier autonome avec émulation tactile.

Les formes empruntent au monde vivant et minéral. Les espèces, les personnages et les équipements sont des créations pour ce jeu. Aucun modèle, portrait, personnage, extrait sonore ou nom d’espèce d’une autre franchise n’a été importé pour ce lot.

## Sous la verrière · 2.30.0

La [verrière](../godot/assets/stand/atelier.webp) et les [six portraits de licence](../godot/assets/stand/licences.webp) ont été générés avec OpenAI pour ce jeu, puis encodés en WebP. La référence des portraits est une vue des six têtes originales du moteur. Ordre dans l’atlas de trois colonnes et deux rangées, de gauche à droite et de haut en bas, Sol, Lou, Taal, Rhun, Ina et Yû. Les portraits sont fixes et distincts des têtes animées. La verrière sert de fond et alimente l’éclairage réfléchi.

Les illustrations de l’accueil et les polices gardent leurs crédits ci-dessous. Le moteur produit les sons mécaniques. La voix optionnelle est fournie à l’exécution par le système du joueur. Aucun enregistrement de voix n’est distribué.

## Captures

Les vues du guide proviennent de la version Web du jeu ou des scènes de vérification de ses modèles et interfaces. Les épreuves de référence portent une légende distincte.

## Avant la grille · 2.29.0

L’[illustration du pilote H08](../godot/assets/stand/avant-grille.png) a été générée avec OpenAI pour le projet. Le [portail](../media/stand/avant-grille.webp) reprend cette illustration en WebP. Le [logotype](../godot/assets/stand/overdrive.svg), les pictogrammes vectoriels, la lumière et le bruit du relais ont été créés pour le jeu. Les vues JPG dans media/stand sont des captures WebGL du moteur, sans retouche. La typographie Barlow Condensed est fournie en Bold et Bold Italic, © 2017 The Barlow Project Authors, [SIL Open Font License 1.1](../godot/assets/stand/OFL.txt).

La [combinaison](../tools/blender/paddock.py) et les [têtes](../godot/scripts/visual/pilot_portrait.gd) sont des géométries originales du projet. Les personnages sont animés dans le moteur.

## Au ras de la piste · 2.28.0

Les [ponts roulants](../godot/scripts/world/dock_hoist.gd), les [vitrines](../godot/scripts/visual/shopfront.gd), les [volets](../godot/scripts/mecha/cooling_vanes.gd) et le [viaduc](../godot/scripts/visual/viaduct.gd) sont construits dans Godot par les scripts du jeu. Les écrans, les pictogrammes et les mécanismes emploient des formes originales. Les matériaux reprennent les textures déjà documentées pour le hangar et les pistes. Aucun nouveau modèle ou enregistrement extérieur.

Les [quatre captures du guide](../media/piste-228/) proviennent du jeu en WebGL 2 sous Chromium. Les scènes de contrôle positionnent le pilote de Néréide devant l’arcade et au Hangar 08. Les deux autres vues viennent d’une même rediffusion de course.

## Après la pluie · 2.27.0

Les [installations du virage ouest](../godot/scripts/visual/port_landmark.gd), les façades et le [portique de lavage](../godot/scripts/world/service_bay.gd) utilisent des géométries procédurales du projet. Les gouttes, les sillages et les projections sont calculés dans des shaders dédiés. Cette révision n’ajoute aucune ressource externe.

## Éclat des circuits · 2.26.0

Le [kit des équipages](../godot/assets/paddock/crew.glb) est généré par [le script Blender du projet](../tools/blender/paddock.py). Les dix modules partagent leurs régions de couleur et leurs articulations avec les personnages du quai. Les [cartes de relief](../godot/scripts/visual/armor_atlas.gd) et les [petits reliefs du terrain](../godot/scripts/visual/sector_stream.gd) sont procéduraux. Le plateau et les rues réutilisent les textures du manifeste ci-dessous.

## Édition Godot 2.24.0 · Rivages

Le [manifeste](../godot/assets/textures/openai/manifest.json) répertorie 80 images OpenAI originales avec leur consigne de génération, leur identifiant, leurs dimensions, leur emploi et leur SHA-256. Les vingt dernières entrées complètent les 60 de la réunion des branches. Les aperçus Web de `media/rivages` proviennent de ces originaux. Les photos du rapport de validation sont des captures du jeu et du navigateur.

| Original | Pixels | Utilisation |
|---|---|---|
| [dock_plating.png](../godot/assets/textures/openai/dock_plating.png) | 1254 × 1254 | Plaques en titane des quais et des huit terrasses. Détail en relief, abrasion et rugosité du shader des ateliers. |
| [oree.png](../godot/assets/textures/openai/oree.png) | 1983 × 793 | Panorama de la vallée et entrée de la carte • Orée |
| [ione.png](../godot/assets/textures/openai/ione.png) | 1983 × 793 | Panorama de la vallée et entrée de la carte • Ione |
| [or_west.png](../godot/assets/textures/openai/or_west.png) | 1983 × 793 | Contrechamp du panorama et reflets du ciel • Orée |
| [io_west.png](../godot/assets/textures/openai/io_west.png) | 1983 × 793 | Contrechamp du panorama et reflets du ciel • Ione |
| [or_strand.png](../godot/assets/textures/openai/or_strand.png) | 1254 × 1254 | Albédo et relief fin du sol • Orée |
| [io_strand.png](../godot/assets/textures/openai/io_strand.png) | 1254 × 1254 | Albédo et relief fin du sol • Ione |
| [or_wall.png](../godot/assets/textures/openai/or_wall.png) | 1254 × 1254 | Matériau des troncs et voûtes • Orée |
| [io_wall.png](../godot/assets/textures/openai/io_wall.png) | 1254 × 1254 | Matériau des cristaux et voûtes • Ione |
| [or_log.png](../godot/assets/textures/openai/or_log.png) | 1254 × 1254 | Six illustrations du journal des relais • Orée |
| [io_log.png](../godot/assets/textures/openai/io_log.png) | 1254 × 1254 | Six illustrations du journal des relais • Ione |
| [or_crowns.png](../godot/assets/textures/openai/or_crowns.png) | 1254 × 1254 | Feuilles découpées sur les branches à différentes hauteurs et en lisière • Orée |
| [freight.png](../godot/assets/textures/openai/freight.png) | 1254 × 1254 | Six illustrations des convois régionaux dans les briefings et le journal de bord |
| [cargo_skin.png](../godot/assets/textures/openai/cargo_skin.png) | 1254 × 1254 | Albédo de la coque et des nacelles des cargos régionaux |
| [flora.png](../godot/assets/textures/openai/flora.png) | 1254 × 1254 | Six plantes de bord de piste en atlas transparent, une végétation par région |
| [twelve.png](../godot/assets/textures/openai/twelve.png) | 1254 × 1254 | Les six chapitres de la plaque des Douze sur la ligne de transit |
| [wildlife.png](../godot/assets/textures/openai/wildlife.png) | 1254 × 1254 | Carnet des six espèces migratrices en vol |
| [plumage.png](../godot/assets/textures/openai/plumage.png) | 1254 × 1254 | Albédo des six espèces volantes articulées en pleine course |
| [geology.png](../godot/assets/textures/openai/geology.png) | 1254 × 1254 | Détail du relief au sol des six régions, des berges et de la glace |
| [rivages.png](../godot/assets/textures/openai/rivages.png) | 1672 × 941 | Illustration d’accueil d’Orée, dans Godot et sur le portail Web |

## Édition Godot 2.18.0 · Terres libres

Les 22 nouveaux originaux produits avec OpenAI pour ce jeu portent le [manifeste](../godot/assets/textures/openai/manifest.json) à 60 images. Chaque entrée donne le prompt, l’identifiant de génération, les dimensions sources, les usages et l’empreinte SHA-256. Les fichiers PNG d’origine sont conservés avec leurs paramètres d’import Godot. Le jeu utilise des textures compressées avec mipmaps.

| Fichiers | Dimensions de chaque original | Intégration |
|---|---|---|
| `outlands.png` | 1 672 × 941 | Accueil des Terres libres, raids et chargement Windows et Web |
| `kharis`, `nacre`, `vesper`, `silex` et leurs quatre contrechamps `*_west` | 1 983 × 793 | Fiches de région, ciel et horizon réfléchi au sol |
| `*_strand` et `*_wall` | 1 254 × 1 254 | Quatre substrats de terrain et quatre matériaux de paroi en projection triplanaire |
| `*_log` | 1 254 × 1 254 | Quatre planches de six illustrations des transmissions des relais |
| `flightdeck.png` | 1 254 × 1 254 | Matières du tableau de bord, poignées et instruments |

Les préfixes kh, na, ve et si désignent respectivement Kharis, Nacre, Vesper et Silex. Les [captures de l’audit](audits/2.18.0.md) proviennent du jeu. Les reliefs, la géométrie des sites, les engins, les traces et les animations sont calculés par le moteur. L’icône du projet reprend le [monogramme du portail](../media/icon.svg). Les effets de sillage, les transitions sous abri et les retours du courrier sont synthétisés en cours de jeu. Aucun morceau musical externe n’a été ajouté.

## Édition Godot 2.14.0

Deux originaux OpenAI de 1 254 × 1 254 px ont été produits pour les environnements de course. Ils portent le catalogue à 38 PNG. Le [manifeste](../godot/assets/textures/openai/manifest.json) donne la description source, l’identifiant de génération et l’empreinte SHA-256 de chaque image.

- [Strata](../godot/assets/textures/openai/strata.png) réunit quatre surfaces de grès, glace, basalte et mousse. Le shader les projette dans les trois axes, avec des marges entre quadrants.
- [Stratos](../godot/assets/textures/openai/stratos.png) fournit le verre, les éclairages et les montants des tours du circuit urbain. Les antennes et les rebords sont des géométries Godot.

Le [volume de densité](../godot/assets/textures/cloud_density.res) est calculé par [ce générateur déterministe](../godot/tests/bake_cloud_density.gd) avec le moteur de rendu actif. Les autres phénomènes sont dessinés en temps réel dans les shaders. Les captures de l’[audit](audits/2.14.0.md) et la vignette du site proviennent du jeu.

## Édition Godot 2.9.0

Les quatre nouveaux originaux OpenAI figurent parmi les 36 PNG du [manifeste](../godot/assets/textures/openai/manifest.json). Les sources y conservent leurs dimensions, leurs instructions de génération, leur identifiant et leur empreinte. Les matériaux de course chargent les images importées par Godot.

| Image | Dimensions | Usage |
|---|---|---|
| `sky_meridian.png` | 1 774 × 887 | Fonderie Néon, Faille Écarlate, Arc Polaire et Cimetière Orbital |
| `sky_frontier.png` | 1 774 × 887 | Canopée d’Azura, Couronne Tempête, Tranchée Hadale et Circuit Zéro |
| `circuit_deck.png` | 1 254 × 1 254 | Plaques de roulage, combinées avec la texture du monde |
| `league_strip.png` | 2 172 × 724 | Glissières et flèches sur l’extérieur des courbes |

## Historique Godot 2.8.0

Le [manifeste](../godot/assets/textures/openai/manifest.json) réunissait les 32 fichiers PNG, leurs dimensions, leurs identifiants de génération et leurs empreintes. Onze nouvelles images ont été générées avec OpenAI pour ce jeu.

| Fichiers | Destination |
|---|---|
| `paddock.png` | Illustration de l’accueil et fond des menus |
| `walkers.png`, `gliders.png` | Dix illustrations de catégories |
| `worlds_inner.png`, `worlds_outer.png` | Huit paysages de circuit |
| `rivals.png` | Neuf portraits de rivaux |
| `powerups.png` | Huit pictogrammes transparents pour le Codex et la course |
| `shell.png`, `servo.png`, `thermal.png`, `optics.png` | Émail, acier, pièces chaudes et verre des modèles 3D |

L’import Godot conserve les PNG sources en pleine définition. Les fichiers `.png.import` fixent la qualité de compression du jeu à 0,92 pour les illustrations et les icônes ou 0,86 pour les surfaces. Des niveaux de résolution supplémentaires sont calculés pour les surfaces 3D. Ces réglages font partie de l’empreinte des sources de l’export.

Les [régions des planches](../godot/scripts/ui/league_art.gd) sont identifiées par les clés du catalogue. Les modèles et pistes jouables restent procéduraux. Le test du menu contrôle les 35 découpes. La commande `npm run progress` vérifie les PNG, le catalogue et les empreintes.

## Key art MECHA OVERDRIVE

- **Fichier** : `media/openai/mecha-overdrive-hero.png`
- **Date de génération** : 21 août 2026
- **Outil** : générateur d’images OpenAI intégré à Codex
- **Références fournies** : aucune
- **Usage** : menu web, présentation du dépôt et écran d’accueil Godot

### Prompt archivé

> Use case: stylized-concept. Asset type: 16:9 game menu and public presentation hero background. Primary request: original cinematic key art for MECHA OVERDRIVE, a high-speed science-fiction mech racing game. Scene/backdrop: an elevated orbital-industrial race circuit curving through a vast neon shipyard above a planet, magnetic guard rails, sparks, heat haze and distant construction gantries. Subject: three unmistakably different original racing machines in the lower half: a fast athletic biped racer leading, a wide armored tripod challenging on the inside line, and a sleek hover racer boosting on the outside; silhouettes of quadruped and tracked competitors farther back. Style/medium: premium real-time 3D game key art, stylized realism, physically plausible hard-surface materials, original designs. Composition/framing: wide 16:9 chase-camera angle close to the track, strong depth and readable racing lines, focal machines kept below the middle, darker clean negative space across the upper center for menu UI. Lighting/mood: electric cyan track light, restrained magenta reactor glow, amber sparks, cold orbital darkness, urgent competitive energy. Color palette: deep navy and graphite, cyan, controlled magenta, small amber highlights. Materials/textures: battle-worn painted metal, carbon composite, glowing reactor vents, rubberized joints, polished magnetic rails. Constraints: original franchise-neutral mech designs; clearly racing vehicles rather than humanoid warriors; accurate number of supports for the biped and tripod; no weapons firing; no characters outside vehicles; no text, no logo, no UI, no watermark, no collage. Avoid: resemblance to Transformers, Gundam, Star Wars, Mario Kart, or any existing licensed design; illegible machinery; extra limbs on the foreground racers.

### Statut

Asset original créé pour le projet. Aucune œuvre de franchise n’a été copiée ou fournie comme référence d’entrée. Une vérification juridique séparée reste recommandée avant exploitation commerciale ou dépôt de marque.

## Matériaux gameplay OpenAI — édition Godot 2.1.0

Les quatre images suivantes ont été créées le 22 août 2026 avec la génération d’images intégrée d’OpenAI, en mode **nouvelle génération raster**, sans image de référence :

| Fichier | Identifiant de génération | Usage runtime |
|---|---|---|
| `godot/assets/textures/openai/mecha_armor.png` | `exec-16c591eb-ae6f-4299-8676-8b64e361df05` | armures et panneaux modulaires des dix méchas |
| `godot/assets/textures/openai/track_surface.png` | `exec-051ea44d-aee8-4ca1-af66-c742959fca37` | chaussées et épaules magnétiques des huit circuits |
| `godot/assets/textures/openai/cockpit_composite.png` | `exec-12d4b298-d001-412b-b218-70544aed3470` | verrières, intérieurs et composites de cockpit |
| `godot/assets/textures/openai/environment_panels.png` | `exec-02f22be6-b9a3-4b1f-9ab1-cdb51b864226` | barrières, accessoires et décors procéduraux |

Le manifeste machine lisible [`../godot/assets/textures/openai/manifest.json`](../godot/assets/textures/openai/manifest.json) archive les prompts complets, les contraintes d’originalité, les identifiants, la date, le générateur et les usages. Les images ne contiennent ni texte, ni logo, ni marque, ni élément provenant d’une franchise tierce.

### Intégration

`MaterialLibrary` charge les quatre PNG et leur applique répétition UV, filtrage anisotrope, métallicité et rugosité. `MechaFactory`, `MechaVisualModules` et `TrackFactory` les consomment sur les dix architectures, leurs modules, les huit pistes et leurs décors. Les géométries restent originales et procédurales ; seules leurs surfaces sont bitmap.

### Statut

Assets originaux créés pour MECHA OVERDRIVE. Une vérification juridique séparée reste recommandée avant exploitation commerciale ou dépôt de marque.

## Vague de matériaux OpenAI — édition Godot 2.2.0

Huit images supplémentaires ont été créées le 22 août 2026 avec le générateur d’images OpenAI intégré, en nouvelle génération raster et sans image de référence :

| Fichier | Identifiant de génération | Usage runtime |
|---|---|---|
| `mecha_armor_light.png` | `exec-f3283ae3-c283-4934-bec0-21fe701a8d89` | armures Commandement, Essaim et Expérimental |
| `mecha_armor_heavy.png` | `exec-6a5fb823-16bc-4636-a01c-a528ba12fe40` | armures Stabilisé et Sol |
| `module_energy.png` | `exec-eea59f4d-b101-4cfc-9993-4dcae020385b` | six silhouettes de noyau |
| `module_mobility.png` | `exec-9aafcc4a-cefa-4c81-b67a-8b58229f05f9` | six silhouettes de mobilité |
| `module_utility.png` | `exec-b66cb30c-f20f-48a0-adc9-ace8ea63cfd0` | six silhouettes utilitaires |
| `track_thermal.png` | `exec-c3543a32-c68c-4a26-b3f7-747ab5d7eeb5` | Fonderie Néon et Circuit Zero |
| `track_cryo.png` | `exec-1f760e08-e083-444a-a6bf-4316d996e711` | Arc Polaire et Tranchée Hadale |
| `garage_bay.png` | `exec-6bdc26bf-1421-4369-859e-34366af46e50` | sol et panneaux de la prévisualisation 3D |

À l’issue de cette vague, le manifeste schema 2 archivait douze textures avec rôle, dimensions, empreinte SHA-256, prompt complet et identifiant de génération. Les originaux restent dans le dossier de générations Codex ; les copies runtime sont celles versionnées dans le projet.

### Statut

Ces surfaces sont des créations originales du projet, sans texte, logo, marque, UI ou référence d’image tierce. Elles sont réellement branchées sur `MaterialLibrary`, `MechaFactory`, `MechaVisualModules`, `TrackFactory` et la baie interactive du garage.

## Vague décors, cérémonie et locomotion — édition Godot 2.3.0

Cinq images supplémentaires ont été créées le 22 août 2026 avec le générateur d’images OpenAI intégré, sans image de référence :

| Fichier | Identifiant de génération | Usage runtime |
|---|---|---|
| `prop_industrial.png` | `exec-b7ff9eed-fc53-4054-9e38-f606ba8e7535` | accessoires industriels, portiques et structures orbitales |
| `prop_biome.png` | `exec-0196728b-09dc-43b2-992a-f228ab7ebbba` | racines, roches, cristaux, monolithes et biomes |
| `prop_urban_wet.png` | `exec-df7d346b-272f-4968-8e6a-c0f00a091bda` | tours, barrières et tribunes urbaines humides |
| `race_ceremonial.png` | `exec-0f574bb4-6b07-4846-8e62-05ad41336015` | départ/arrivée, introduction et podium |
| `locomotion_antigrav.png` | `exec-02f2e6d7-08b7-4f68-8c17-2577569c00e6` | bi-propulseur Aether, couplages et éléments antigravité |

Les cinq PNG de cette vague mesurent 1254 × 1254 et portaient alors le total runtime à dix-sept. Le manifeste schema 2 contient dimensions et SHA-256 vérifié pour chaque fichier. Les prompts imposent une conception originale sans texte, logo, marque, watermark ni langage visuel reconnaissable de franchise. Les originaux sont conservés dans le dossier de générations Codex et les copies runtime sont versionnées sous `godot/assets/textures/openai/`.

## Grand Tour et équipe du Hangar 08 — édition Godot 2.4.0

Deux images originales supplémentaires ont été créées le 25 août 2026 avec le générateur d’images OpenAI intégré, sans image de référence :

| Fichier | Identifiant de génération | Dimensions | Usage runtime |
|---|---|---:|---|
| `intergalactic_crown_race.png` | `exec-54ffb898-d371-4a31-a9c6-b3e03604a01b` | 1672 × 941 | illustration plein écran de l’introduction du Grand Tour des Huit Mondes |
| `garage_crew.png` | `exec-ea509e00-8ff5-4c76-872f-05926e8257ae` | 1254 × 1254 | combinaisons des mécaniciens, coques des robots de maintenance et outils du garage |

Le key art réserve volontairement une zone sombre à gauche pour le récit et place la rivalité Vex/Hangar 08 dans la moitié droite. La texture d’équipe combine textile technique, plaques de service et signaux cyan/ambre afin de rester lisible sur les personnages procéduraux légers du hangar.

Les deux prompts complets, empreintes SHA-256, dimensions et usages sont archivés dans le manifeste schema 2, qui décrit désormais dix-neuf assets. Les contraintes de génération interdisent texte, logo, UI, watermark et reprise de design de franchise. Les personnages et véhicules sont des créations originales de MECHA OVERDRIVE ; l’inspiration générale du paddock spatial n’emploie aucun personnage, costume ou accessoire tiers.

## Détails de production méchas et circuits — édition Godot 2.5.0

Deux textures originales supplémentaires ont été créées le 25 août 2026 avec le générateur d’images OpenAI intégré, en mode nouvelle génération raster et sans image de référence :

| Fichier | Identifiant de génération | Dimensions | Usage runtime |
|---|---|---:|---|
| `mecha_detail_panels.png` | `exec-030beee4-1803-4c03-b785-4bb5f149d15d` | 1254 × 1254 | panneaux secondaires, évents, trappes et micro-détails des dix architectures |
| `track_infrastructure_detail.png` | `exec-8f153011-8e63-4ef7-bcd3-7cdcbc7d9c86` | 1254 × 1254 | portiques, tribunes, tours de maintenance, barrières et bâtiments de service |

Les deux images sont des textures carrées à densité uniforme, conçues pour rester lisibles sur des primitives procédurales et pour se répéter sans imposer de silhouette. Les contraintes excluent texte, logo, marque, watermark, personnage, véhicule et langage visuel reconnaissable de franchise.

Le manifeste schema 2 archive les prompts finaux complets, les identifiants, les dimensions, les usages et les SHA-256 vérifiés. Il décrit désormais vingt-et-un assets runtime ; les copies projet sont stockées sous `godot/assets/textures/openai/` et les originaux restent dans le dossier de générations Codex associé à cette exécution.

### Statut

Les copies runtime sont versionnées sous `godot/assets/textures/openai/`. Les originaux restent dans le dossier de générations Codex. Une vérification juridique séparée des noms commerciaux reste recommandée avant une diffusion mondiale.
