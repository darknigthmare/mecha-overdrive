# MECHA OVERDRIVE — édition Godot 3D

Cette arborescence contient l’édition principale **2.31.0 · Corps étrangers** de **MECHA OVERDRIVE: Circuit Zero**, développée pour **Godot 4.7.2** en GDScript et 3D procédurale détaillée.

## 2.31.0 · Corps étrangers

**Douze espèces non humanoïdes rejoignent les six bipèdes.** Oko marche sur huit pattes, Nao est une colonie de champignons et Miiri un banc qui pilote autour d’un relais commun. Les douze dossiers illustrés dans **Codex → Univers** décrivent comment ces espèces se déplacent et communiquent.

- Ouvrez **Pilotes → Au sol** ou **En suspension**. Utilisez les onglets, les flèches gauche et droite depuis la liste, les touches de page ou **LB et RB**.
- Validez une licence. **Morphologie** montre le corps entier. **T** ou **X** lance un essai en deux temps. Dans **Capteurs**, cette commande déclenche la radio.
- **Affecter** enregistre le pilote sur le châssis actif, sans frais. Le choix reste visuel. Les performances dépendent de la machine.
- Explorez un port à pied. Quatre voyageurs non humanoïdes circulent sur le quai et quatre autres en ville. Les porteurs et les techniciens qui travaillent avec des outils gardent leur équipement.

[Les douze fiches et les captures](../docs/guide-circuit-zero.html#pilotes231) · [Au sol](../docs/SOL_231.md) · [En suspension](../docs/PELAGIQUES_231.md) · [Dans la cabine](../docs/CABINES_231.md)

## 2.30.0 · Sous la verrière

Dans **Pilotes**, choisissez une des six licences bipèdes pour l’essayer en 3D. **Affecter** enregistre ce choix sur le châssis actif, sans frais. **Retour** quitte l’essai.

**I** ou **Y** ouvre la cabine. Choisissez la combinaison, le portrait ou la machine. **T** ou **X** lance le contrôle correspondant. Les mains se referment, la radio appelle le stand ou le moteur passe du ralenti à la pleine charge avant de refroidir. La vue animée a sa propre mesure dans **Options → Fluidité**.

[Visite guidée](../docs/VERRIERE_230.md) · [Visages et parole](../docs/VISAGES_230.md) · [Gants et interactions](../docs/GANTS_230.md) · [Guide illustré](../docs/guide-circuit-zero.html#stand229)

## 2.29.0 · Avant la grille

Depuis le stand, **I** ou **Y** ouvre **Inspection 3D**. Passez de la combinaison au portrait et à la machine équipée. Utilisez **J** et **L**, les gâchettes hautes ou un glissement pour pivoter. À la manette, **A** valide et **B** revient en arrière.

Dans **Jouer**, parcourez les quatre formats pour afficher le plan et le relief d’un tour. Dans **Hangar à pied**, choisissez une adresse sur le plan. Les repères de la visière suivent alors le chemin au sol.

[Commandes et inspection](../docs/AVANT_GRILLE_229.md) · [Visages](../docs/VISAGES_229.md) · [Silhouettes](../docs/SILHOUETTES_229.md) · [Visière](../docs/VISEUR_229.md)

## 2.28.0 · Au ras de la piste

Dans le hangar, appuyez deux fois sur **V** pour passer à hauteur du pilote. Faites glisser la vue ou utilisez **J** et **L** pour suivre une caisse de votre rampe au support suspendu. En ville, regardez les bornes de l’arcade et revenez au marché après la tombée de la nuit.

Une fois la course terminée, choisissez **Revoir la course** et activez **T** ou **TV**. Huit postes par circuit filment le duel. Passez au rival avec **P** et remontez au contact. La caméra reprend le même angle au même instant.

[Commandes et circuit](../docs/PISTE_228.md) · [Ponts roulants](../docs/QUAIS_228.md) · [Vitrines](../docs/VITRINES_228.md) · [Volets de refroidissement](../docs/REFROIDISSEMENT_228.md)

## 2.27.0 · Après la pluie

Reprenez une course de rue depuis les résultats et suivez le rival qui vous a dépassé. La barre de lecture permet de remonter au contact et de le revoir au quart de la vitesse. Les huit quartiers ont chacun un repère mécanique et une météo qui suit le curseur. À Néréide, la pluie forme des anneaux dans les flaques en Ultra.

Dans Nexus TV, les nouveaux films conservent les traces du passage dans les dunes, la neige ou l’eau. Les mécaniciens accompagnent le lavage au retour. Pour mesurer le coût des effets sur votre appareil, ouvrez **Options → Fluidité** après une partie.

[Visite des huit quartiers](../docs/APRES_LA_PLUIE_227.md) · [Relecture en ville](../docs/REPLAY_URBAIN_227.md) · [Films de Ligue et de l’Atlas](../docs/FILMS_227.md) · [Équipe de maintenance](../docs/ATELIER_227.md)

## 2.26.0 · Éclat des circuits

[Les dix nouveautés](../docs/ECLAT_226.md) · [Armures et lavage](../docs/ARMURES_226.md) · [Appuis et glissières](../docs/APPUIS_226.md) · [Pilotes et tribunes](../docs/PILOTES_226.md)

Les lanceurs LANCER_ULTRA.bat et LANCER_ULTRA.sh demandent Forward+ et Vulkan. Le jeu autonome, la version web et les lanceurs locaux habituels utilisent WebGL 2. Les fonctions de rendu ne modifient ni les chronos ni les profils sauvegardés.

## 2.25.0 · Ligue vivante

[Visite et radio](../docs/LIGUE_225.md) · [Courses urbaines](../docs/RUES_225.md) · [Appuis](../docs/MORPHOLOGIES_225.md) · [Séances en piste](../docs/SEANCES_225.md)

La physique de chaque famille est calculée dans [ground_response](scripts/race/ground_response.gd). [track_session](scripts/race/track_session.gd) mesure les tours individuels et pilote les neutralisations. [league_teams](scripts/data/league_teams.gd) modifie les engagements à la validation du résultat. [grid_walk](scripts/ui/grid_walk.gd) réutilise le garage pour les visites, la formation et le retour.

## 2.24.0 · Rivages

**Terres libres → Orée → Le Chant des essaims** permet de comparer trois choix de trajectoire. Le portail et le hangar à pied conduisent au même mode. Six zones de 1,92 km de côté accueillent 24 sprints, six Ruées à ordre libre, six Deltas à trois fourches et douze raids. L’atelier de spéciales édite les itinéraires personnels. La carte et le carnet de ciel servent à l’exploration.

Les reliefs et les obstacles relèvent de [frontier_course](scripts/world/frontier_course.gd). [frontier_atlas](scripts/data/frontier_atlas.gd) et [frontier_roadbook](scripts/world/frontier_roadbook.gd) alimentent le jeu et l’[atlas Web](../docs/atlas-rivages.html). Après une modification de la géographie, exécuter `godot --headless --path godot --script res://tests/frontier_catalogue_test.gd -- --write` depuis la racine, puis `npm run qa` après réexport. [Contrôles et captures](../docs/audits/2.24.0.md).

## 2.23.0 · Grand Tour et Terres libres

Les versions 2.18.0 à 2.22.0 de la branche du Grand Tour rejoignent les Terres libres de la branche principale. Les trois parcours de carrière conservent leurs données dans le profil v6. Les circuits de la Ligue ont quatre variantes. Les pistes de terrain gardent leur règlement et leur carte. Les enregistrements restent distingués par version de parcours. Le chargeur hors ligne vérifie aussi chaque morceau du paquet du jeu.

## 2.18.0 · Terres libres

**Accueil → Terres libres → Kharis → Exploration libre**. Choisissez le Pod, partez entre les miroirs et visez une voie haute rose. La première traversée complète recharge le réacteur. Sur Nacre, prenez de l’élan avant un anneau violet. Sur Vesper, passez sous le train. Sur Silex, cherchez la sortie du puits sans suivre le convoi.

- **Quatre régions de 1,92 km de côté.** Chacune offre quatre sprints de point à point et une Ruée à quatre signaux. Gardez une grille dédiée ou choisissez explicitement le format mixte en course rapide. Pas de tours ni d’armes en terrain libre.
- **En exploration**, M ou Select ouvre la carte et le journal. Rejoignez un relais, entrez dans une aire de départ verte ou choisissez une mission de courrier. Espace ou A change la cible ou lance l’épreuve dans son aire. En Ruée, comparez les ordres possibles depuis votre position réelle.
- **Cinq raids** traversent les quatre territoires. Chaque série possède sa propre récompense. Une Coupe et un raid en cours peuvent coexister. La suspension conserve les points et reprend à la grille de la manche en cours.
- **Douze livraisons, 24 archives, 24 records de saut et 16 voies hautes** jalonnent les régions. Pause → Studio photo fige l’exploration, y compris pendant une livraison. Choisissez le cadrage, le soleil et la météo puis enregistrez le PNG.
- **Commandes et règles**. Options → Commandes permet de changer les onze actions au clavier et à la manette. Le bouton de classe du briefing compare les pièces choisies et celles qui prendront le départ. Les gains sont calculés sur la durée de référence du couple parcours et catégorie.
- **Web hors ligne**. Depuis le menu principal du jeu 3D, choisissez Hors ligne puis Installer en restant connecté. Attendez la confirmation avant de quitter. Une fois la copie prête, rouvrez la même adresse dans le même navigateur. Le stockage peut être évincé par le navigateur. Mettre à jour conserve la précédente copie en cas d’échec de vérification. La copie du jeu et les sauvegardes de pilote sont indépendantes.

### Préparer une distribution

Importer les ressources avec Godot 4.7.2 et installer les modèles d’export correspondants. Depuis la racine du dépôt, après avoir créé les dossiers de sortie, exécuter les commandes suivantes.

```sh
godot --headless --path godot --editor --quit
godot --headless --path godot --export-release Web ../godot3d/mecha-overdrive.html
npm run stamp:godot-web
npm run qa
npm run progress
godot --headless --path godot --export-release "Windows Desktop" ../dist/Windows/MechaOverdrive.exe
```

Le modèle Web est sous `web/launch.html`. La commande de signature des empreintes copie le gestionnaire hors ligne depuis `web/offline.js`. Les neuf fichiers essentiels du jeu sont vérifiés avant activation. Le dixième fichier contrôlé par `build.json` est le gestionnaire. Conserver les deux fichiers Windows, `.exe` et `.pck`, dans le même dossier avec les mentions de licence.

## Ouvrir le projet

Dans le gestionnaire de projets Godot :

1. choisir **Importer** ;
2. sélectionner `godot/project.godot` ;
3. ouvrir le projet ;
4. lancer le projet avec `F5`.

La scène principale configurée est `res://scenes/app.tscn`.

Depuis la racine du dépôt :

```bash
godot --editor --path godot
godot --path godot
```

Sous Windows, remplacez `godot` par le chemin de `Godot_v4.7.2-stable_win64.exe` ou de la variante console.

## Navigation et vérification

Depuis l’accueil, **Jouer** sépare épreuve, catégorie, circuit et briefing. Seules les courses Open acceptent plusieurs catégories. Dans le hangar, les sept tiroirs laissent le modèle visible pendant les essais. Les vignettes du catalogue sont des illustrations. Le hangar affiche la géométrie réellement équipée.

La [bible](../docs/BIBLE_DU_JEU.md) et le [tableau de progression](../docs/PROGRESSION.md) distinguent le contenu livré des extensions envisagées.

```bash
godot --headless --path godot --script res://tests/menu_flow_test.gd
godot --headless --path godot --script res://tests/career_integrity_test.gd
godot --path godot --resolution 1280x720 --script res://tests/commercial_visual_capture.gd
```

## 2.22.0 · Le Grand Tour

[Circuits évolutifs](../docs/PISTES_222.md) · [Villes](../docs/VILLES_222.md) · [Épaves](../docs/CASSE_222.md) · [Arrêts aux stands](../docs/STANDS_222.md) · [Vaisseau](../docs/VAISSEAU_222.md) · [Championnat](../docs/GRAND_TOUR_222.md)

- Un secteur évolutif sur chacun des 32 tracés. Les modifications et les débris des contacts importants sont rejoués dans le film de course.
- Huit villes à parcourir à pied, onze destinations par ville, marché de nuit, deux jeux d’arcade et sprints observables depuis les tribunes.
- Huit séries exclusives restaurables. Dépose, pièces en soute, pose, engagement, revente et démantèlement.
- Arrêts en course avec trois services chronométrés, spécialistes actifs, arbitrage du box et choix autonomes des adversaires.
- Trois vaisseaux, huit pièces par pont, hangar extensible, exposition des restaurations, jardin, équipage et vue orbitale.
- Huit week-ends avec essais libres, contrôle technique, chronos, grille, épreuve, podium, contrats et réactions de la presse.

## 2.21.0 · Du quai à la piste

[Quartiers](../docs/QUARTIERS_221.md) · [32 tracés](../docs/TRACES_221.md) · [Écurie](../docs/ECURIE_221.md) · [Essais, rivalités et débrief](../docs/PADDOCK_221.md)

Les essais privés utilisent la simulation de course et reviennent au point de départ. Le classement, les coupes, le dernier film et les crédits restent séparés de ces séances.

## 2.20.0 · Les huit escales

[Escales et reconnaissance](../docs/ESCALES_220.md) · [Réparations](../docs/RETOUR_220.md) · [Rivaux et livraisons](../docs/VIE_QUAIS_220.md) · [Raccourcis](../docs/RACCOURCIS_220.md)

Les essais dock_ports, dock_repair, dock_life et shortcut contrôlent la lecture des secteurs, les échanges avec le profil, les interventions et les passages ouverts aux autres pilotes.

## 2.19.0 · Hangar à pied

[Visite guidée](../docs/HANGAR_08.md) · [Commerces](../docs/COMMERCES_219.md) · [Trajectoires](../docs/TRACES_219.md). Le plan M déplace le pilote sur le même sol que la marche manuelle. Chaque obstacle sert également au calcul du chemin. Les quatre suites dock_walk, dock_ship, dock_shop et track_lines vérifient les trajets, les volumes, les achats et les règles sportives.

## 2.18.0 · Les Convois libres

[Huit missions du Hangar 08](../docs/CONVOIS_LIBRES.md) et [références de conception](../docs/INSPIRATIONS_COURSE.md). Les tests convoy_menu, convoy_drive et convoy_season vérifient le parcours de sélection, les leviers du Pod, les avaries, les six portes, les primes et la reprise.

## 2.17.0 · Écuries en piste

**Atelier → Livrée** propose quatre onglets. Sélectionnez la teinte, réglez le motif, la finition et l’accent, puis choisissez vos marques. Le bouton Numéro active les deux chiffres. Pose déplace et redimensionne le groupe sur les flancs. Les sponsors peints sont indépendants du contrat de saison.

**Mes plans** ou la touche **P** ouvre six emplacements par châssis. Gardez une idée de montage avant d’acheter les pièces. Alternez A et B pour comparer les deux machines sous le même angle avec six indices, le solde et le prix des pièces manquantes. Charger un plan le rappelle dans l’atelier. L’achat se confirme séparément.

**Équipe** propose dix-huit pilotes animés. Sept machines montrent le pilote au poste de conduite et les commandes adaptées en vue intérieure. Les trois autres se pilotent à distance.

**Sur les huit circuits**, cherchez les flèches avant la bifurcation. À gauche, la plaque d’assistance change de place selon le tour. À droite, la corde est courte et le boost se coupe. Les contrats de K-17 gardent leur parcours de référence.

## 2.16.0 · Signatures de piste

Dans le volet de personnalisation de l’**Atelier**, choisissez la livrée, essayez les effets et écoutez le moteur. Dans **Pièces**, changez le profil de chaque élément. **Équipe** cadre le pilote entre les deux mécaniciens. Enregistrez pour conserver ces choix sur ce châssis. Ils sont gratuits et ne changent aucune statistique.

Dans **Jouer → Course rapide → Fonderie Néon**, comparez le tunnel de droite et le viaduc de gauche. À l’arrivée, ouvrez la rediffusion puis **Intégrale**. Le bouton **Nexus TV** à l’accueil permet de rouvrir la dernière course. La touche **P** ouvre le studio photo.

Le [style](scripts/data/workshop_style.gd) est enregistré dans le profil v6, par châssis. Les anciennes sauvegardes reçoivent les réglages de série à la lecture. Les indices connus restent stables. La [préparation GL](scripts/visual/grid_warmup.gd) démarre pendant le choix de la course sur Web et mobile. [Atelier](tests/workshop_style_test.gd) et [réalisation](tests/director_test.gd) acceptent -- --capture sous Godot avec GPU. [Le test de fabrication](tests/works_test.gd) accepte -- --all-mounts.

## 2.15.0 · Nexus TV

Le [test de lumière](tests/solar_light_test.gd) accepte -- --capture sous Godot avec GPU. Les [mondes vivants](scripts/visual/living_world.gd) et les [projections](scripts/visual/track_wake.gd) utilisent des MultiMesh. Les [angles de rediffusion](scripts/ui/replay_console.gd) relisent le tampon de fin de course avec la même horloge. Les [commentaires](scripts/audio/race_commentator.gd) utilisent la synthèse française locale si le pilote l’active et qu’une voix est disponible.

## 2.14.0 · Fronts stellaires

Le [suivi des objectifs](../docs/PROGRESSION.md) compte **40 acquis sur 54** (74,1 %), 10 partiels et 4 ouverts.

### Prendre sa licence de saison

1. Depuis **Carrière**, choisissez Free Relay, Argon Vector ou Umbra Lab pour affronter respectivement Mara Vex, Nyx Amani ou Brakk Orlov. Vous pouvez aussi disputer les championnats sans signature via **Jouer**.
2. Choisissez un sponsor. Poste orbitale verse 600 CR pour trois arrivées, Forges IX 900 CR pour deux podiums et Aurore Transits 1 200 CR pour une victoire de manche. Confirmez à l’écran de signature. Le choix reste fixé pour la saison 03.
3. Lancez une Coupe ou reprenez la grille déjà enregistrée. Chaque manche de carrière comporte une cinématique 3D avant le départ et une autre après la validation du résultat. Chacune dure 6,4 s. **Passer** ou **Échap** permet de poursuivre immédiatement.
4. Ouvrez **Bilan de carrière** pour suivre le duel, le titre de catégorie, le Grand Open et le sponsor. **Maîtrises** ouvre les dix Coupes dédiées et marque en or chaque premier titre obtenu depuis la signature. Chacun rapporte 300 CR en plus des primes de saison.

### Lire la piste et régler le rendu

Les [huit fronts](scripts/visual/weather_front.gd) apparaissent dans les huit ciels. La pluie de scories, le mur de sable, le blizzard, la mousson, l’orage électrique et la nuée de cendres réduisent temporairement l’adhérence en course rapide, élimination et Grand Prix. Le HUD prévient trois secondes à l’avance. L’essaim météorique et la marée lumineuse restent visuels. Le chrono et les contrats de K-17 gardent leur adhérence habituelle.

Dans **Options**, les paliers **Éco**, **Équilibré** et **Ultra** règlent l’échelle de rendu 3D à 70 %, 85 % et 100 %, avec un plafond respectif de 3, 7 et 14 échantillons pour les nuages volumétriques. [Auto](scripts/visual/render_quality.gd) adapte ces paliers en course. L’interface et les zones tactiles gardent leur taille. Le réglage des ombres reste indépendant.

Dans **Atelier → Essais → Pannes**, provoquez des chocs sur le même flanc. À 60 % d’usure, le [carénage](scripts/mecha/breakaway_panel.gd) peut se détacher, tourner puis rebondir pendant 1,65 s au maximum. Ce fragment visuel ne gêne aucun pilote. La réparation repose le panneau. Le mouvement réduit désactive l’éjection.

### Reproduire les essais

Depuis la racine du dépôt, utilisez un profil de test séparé. Le scénario de carrière simule deux erreurs d’écriture pour vérifier le rétablissement du solde et du classement. Les deux avertissements correspondants sont attendus.

```bash
godot --headless --path godot --script res://tests/career_season_test.gd
godot --headless --path godot --script res://tests/weather_front_test.gd
godot --headless --path godot --script res://tests/render_quality_test.gd
godot --headless --path godot --script res://tests/breakaway_panel_test.gd
godot --path godot --resolution 1280x720 --script res://tests/career_season_test.gd -- --capture
```

Le dernier essai produit les captures du parcours dans `.tmp/career14/`. La carrière vérifie les dix maîtrises avec des classements imposés et joue une manche complète à huit par les commandes tactiles simulées.

## 2.13.0 · Le relais de K-17

- **Jouer ou Carrière → Contrats de K-17** ouvre trois missions solo de deux tours. Le profil v6 conserve leur progression. Les primes uniques totalisent 2 700 CR et la dernière mission débloque la teinte Givre.
- **Atelier → Essais → Pannes** permet de comparer les deux côtés après un choc puis de suivre la remise en place des pièces en 0,96 s.
- **Options → Ombres en piste** permet de changer le réglage par défaut. Le Web utilise les ombres de contact et le natif les ombres dynamiques. La [revue 2.13.0](../docs/audits/2.13.0.md) détaille les mesures de préparation par étapes.

Depuis la racine du dépôt, ces trois commandes vérifient les contrats, les animations des avaries et les deux premières secondes d’une grille par catégorie.

```bash
godot --headless --path godot --script res://tests/k17_contract_test.gd
godot --headless --path godot --script res://tests/impact_rig_test.gd
godot --headless --path godot --script res://tests/category_pack_test.gd -- --quick
```

Retirez `-- --quick` pour reproduire les [80 grilles de huit pilotes](../docs/audits/2.13.0-grilles.md), soit un tour par catégorie et par circuit. Remplacez-le par `-- --endurance` pour trois tours sur dix grilles ou par `-- --endurance --control` pour répéter ce dernier essai sans objets.

## Contenu

- **10 catégories de course** : Pod, Cycle, Rouleur, Bipède lourd, Tripode, Quadrupède, Hexapode, Octopode, Hover et Land Speeder ;
- **4 modes** : Course rapide, Contre-la-montre, Élimination et Grand Prix ;
- **8 circuits homologués de 35 à 42 m** : Fonderie Néon, Faille Écarlate, Arc Polaire, Cimetière Orbital, Canopée d’Azura, Couronne Tempête, Tranchée Hadale et Circuit Zero ;
- **11 championnats** : dix coupes strictement mono-catégorie et le Grand Open des Huit Mondes ;
- **18 modules** répartis entre noyau, mobilité et utilitaire, avec affinités de division, coûts et silhouettes dédiées ;
- **500 configurations de locomotion** : 50 par châssis, issues de dix technologies et cinq géométries, avec aperçu et statistiques réelles ;
- garage plein écran avec vrai modèle 3D, HUD translucide, rotation, pincement, cadrage persistant et équipe mécano animée ;
- **8 objets** de combat/mobilité ;
- grilles limitées au châssis/catégorie actif par défaut, mélange des dix catégories uniquement en Open explicite ;
- garage, peintures, améliorations, codex, HUD, résultats et progression ;
- **38 textures OpenAI** pour les méchas, cockpits, pistes, décors, introduction et équipe mécano. Les nouvelles planches `strata.png` et `stratos.png` couvrent quatre matériaux de relief et les façades de Stratos.
- Grand Tour intergalactique, Mara Vex, onglet des dix pilotes, briefing, compte à rebours, arrivée, podium et épilogue ;
- commandes tactiles multitouch à dix actions et IA profilée avec anticipation, danger, trafic et objets contextuels ;
- grille de départ 2 × 4, contacts et dépassements IA tenant compte des gabarits ;
- circuits et silhouettes construits à l’exécution avec les primitives Godot.

Les classes **Série**, **Préparé** et **Prototype** imposent leurs politiques de modules et leurs plafonds d’amélioration. Chaque châssis conserve 50 montages modulaires, mais sa catégorie reste celle du cadre. Les dix coupes dédiées utilisent des rosters stables de huit concurrents de la même catégorie ; le Grand Open mélange explicitement les dix catégories sur huit manches et se termine exclusivement sur Circuit Zero.

## Contrôles

| Action | Clavier | Manette |
|---|---|---|
| Accélérer | `Z`, `W`, `↑` | `RB` |
| Freiner | `S`, `↓` | `LB` |
| Diriger | `Q`/`D`, `A`/`D`, `←`/`→` | stick gauche |
| Dérive | `Ctrl`, `C` | `B` |
| Surcharge | `Maj`, `X` | `X` |
| Objet | `Espace`, `E`, `Entrée` | `A` |
| Recalage | `R` | `L3` |
| Basculer TPS / cockpit | `V`, `Tab` | `Y` |
| Pause | `Échap` | `Start` |
| Stands | `P` | Croix haut |
| Réacteurs du Pod | `F` et `J` | `LT` et `RT` |
| Carte | `M` | `Select` |

## Sauvegarde v6

La 2.14 ajoute au profil v6 un dossier de saison de version 1. Les anciens profils gardent leur qualification et leur Coupe active. La signature conserve les points et les pilotes déjà engagés. Le résultat, les primes uniques et les maîtrises sont enregistrés ensemble. En cas d’échec, utilisez **Réessayer la sauvegarde** pour valider la manche. Les contrats solo de K-17 restent indépendants.

`SaveSystem` enregistre le profil dans :

```text
user://mecha_overdrive_profile.json
```

Le profil conserve le pilote, les crédits, le châssis, les peintures, les améliorations, l’inventaire de modules possédés, les loadouts modulaires, les locomotions, la vue TPS/cockpit, les records, les statistiques et le championnat enrichi : coupe, catégorie exacte, règlement dédié/Open, classe, roster stable et points. Les profils v2 à v5 migrent vers le schéma v6 en conservant les modules historiques et en installant la locomotion constructeur si nécessaire. Les anciennes grilles de division sont remappées vers la Coupe du châssis actif ; une coupe v3 ne peut toujours pas réécrire ses règles canoniques. Le garage applique achat, peinture, locomotion et équipement dans une transaction unique avec retour arrière sur échec. L’écriture utilise un fichier temporaire et un backup restaurable. Une course DNF ne peut pas créer de record ni verser de récompense.

Le chemin absolu de `user://` dépend du système ; Godot permet de l’ouvrir depuis l’éditeur via **Projet > Ouvrir le dossier de données utilisateur**.

## Tests

Depuis la racine du dépôt, le contrat statique peut être contrôlé sans Godot :

```bash
node tools/validate-godot.mjs
```

Pour forcer l’import et le parse avec le moteur réel :

```bash
godot --headless --path godot --editor --quit
```

Puis lancer le smoke test :

```bash
godot --headless --path godot --script res://tests/smoke_test.gd
```

Puis le contrat des dix catégories :

```bash
godot --headless --path godot --script res://tests/race_category_test.gd
```

Puis le flux de la vraie application :

```bash
godot --headless --path godot --script res://tests/runtime_flow_test.gd
```

Puis les contrats spécialisés :

```bash
godot --headless --path godot --script res://tests/gameplay_safety_test.gd
godot --headless --path godot --script res://tests/garage_preview_test.gd
godot --headless --path godot --script res://tests/mecha_detail_test.gd
godot --headless --path godot --script res://tests/mecha_animation_test.gd
godot --headless --path godot --script res://tests/track_scenery_production_test.gd
```

Le smoke contrôle le contrat général. `race_category_test.gd` vérifie les dix signatures physiques uniques, les 50 variantes de chaque catégorie, les dix Coupes fermées et l’unique Open explicite. Le flux runtime vérifie le parcours réel. Les suites spécialisées couvrent sauvegarde v6, chaussées/gabarits/grille/contacts/difficulté/DNF, garage plein écran, budgets meshes/triangles, animations par locomotion et huit décors multi-LOD. Les résultats confirmés sont consignés dans [`../docs/QA_REPORT.md`](../docs/QA_REPORT.md).

## Organisation

```text
godot/
├── project.godot
├── assets/
│   └── textures/openai/  vingt-et-un PNG et manifeste de provenance
├── scenes/
│   ├── app.tscn
│   ├── main_menu.tscn
│   ├── garage.tscn
│   ├── codex.tscn
│   └── results.tscn
├── scripts/
│   ├── data/       catalogue canonique
│   ├── systems/    sauvegarde et session
│   ├── world/      génération des circuits
│   ├── mecha/      silhouettes et animation
│   ├── race/       simulation et orchestration
│   ├── ui/         écrans et HUD
│   ├── audio/      feedback procédural
│   └── visual/     matériaux OpenAI, modules et profils de circuit
└── tests/
    ├── gameplay_safety_test.gd
    ├── garage_preview_test.gd
    ├── mecha_animation_test.gd
    ├── mecha_detail_test.gd
    ├── race_category_test.gd
    ├── smoke_test.gd
    ├── track_scenery_production_test.gd
    └── runtime_flow_test.gd
```

## Export Web reproductible

Le preset `Web` mono-thread produit l’application dans `../godot3d/`. Les templates d’export officiels Godot 4.7.2 doivent être installés :

```bash
godot --headless --path godot --export-release Web ../godot3d/mecha-overdrive.html
npm run stamp:godot-web
npm run validate
```

Le manifeste `godot3d/build.json` contient l’empreinte des sources et de chaque artefact. Toute modification du projet exige donc un nouvel export et un nouveau stamp avant publication.

L’export Web cible les ordinateurs et mobiles compatibles WebGL2, avec clavier, manette ou commandes tactiles selon l’appareil. L’édition compagnon à la racine conserve en plus son mode PWA hors ligne.

## Frontière avec l’édition web

L’application web à la racine n’est pas un export de ce projet. Elle possède huit châssis et sa propre sauvegarde `localStorage` v1. `godot3d/` est, lui, l’export navigateur exact de cette édition principale. Vercel publie les deux éditions sous le même domaine sans fusionner leurs sauvegardes.
