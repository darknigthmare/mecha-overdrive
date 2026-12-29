# Progression de MECHA OVERDRIVE — Circuit Zero

[Ouvrir le tableau interactif](progression.html) · [Lire la bible du jeu](BIBLE_DU_JEU.md) · [Retrouver le socle historique](GAME_DESIGN_DOCUMENT.md)

**Périmètre.** Jeu solo Godot 3D. Le point de comparaison est la [version 2.7.0](https://github.com/darknigthmare/mecha-overdrive/commit/64f1c4d) et sa [qualification](https://github.com/darknigthmare/mecha-overdrive/commit/e7f4952). La grille suit les mêmes objectifs jusqu’à la 2.24.0. Les revues [2.8.0](audits/2.8.0.md) et [2.9.0](audits/2.9.0.md) documentent les étapes intermédiaires. Les résultats d’exécution et de diffusion de chaque version se lisent séparément dans le [rapport QA](QA_REPORT.md). Le jeu Canvas historique ne contribue pas aux compteurs.

[Circuits évolutifs](PISTES_222.md) · [Villes](VILLES_222.md) · [Épaves](CASSE_222.md) · [Arrêts aux stands](STANDS_222.md) · [Vaisseau](VAISSEAU_222.md) · [Championnat](GRAND_TOUR_222.md)

[Quartiers](QUARTIERS_221.md) · [32 tracés](TRACES_221.md) · [Écurie](ECURIE_221.md) · [Essais, rivalités et débrief](PADDOCK_221.md)

[Escales et reconnaissance](ESCALES_220.md) · [Réparations](RETOUR_220.md) · [Rivaux et livraisons](VIE_QUAIS_220.md) · [Raccourcis](RACCOURCIS_220.md)

[Vérifications 2.19.0](QA_REPORT.md) · [Hangar](HANGAR_08.md) · [Trajectoires](TRACES_219.md) · [Commerces](COMMERCES_219.md)

[Vérifications 2.18.0](QA_REPORT.md) · [Convois libres](CONVOIS_LIBRES.md) · [Tournée](../godot/tests/convoy_season_test.gd) · [Pilotage](../godot/tests/convoy_drive_test.gd) · [Menu](../godot/tests/convoy_menu_test.gd)

[Revue de la 2.17.0](audits/2.17.0.md) · [Plans](../godot/tests/garage_plans_test.gd) · [Pilotes](../godot/tests/pilot_presence_test.gd) · [Livrées](../godot/tests/graphics_test.gd) · [Bifurcations](../godot/tests/world_routes_test.gd)

[Revue de la 2.16.0](audits/2.16.0.md) · [Atelier](../godot/tests/workshop_style_test.gd) · [Modèles](../godot/tests/works_test.gd) · [Jonction](../godot/tests/junction_test.gd) · [Intégrale](../godot/tests/director_test.gd)

[Revue de la 2.15.0](audits/2.15.0.md) · [Test solaire](../godot/tests/solar_light_test.gd) · [Faune et public](../godot/tests/living_world_test.gd) · [Hydraulique](../godot/tests/hydraulic_pack_test.gd) · [Régie](../godot/tests/broadcast_test.gd)

[Revue de la 2.14.0](audits/2.14.0.md) · [Grilles et météo](audits/2.14.0-grilles.md) · [Couronne Tempête](audits/assets/2.14.0-after/tempest.jpg) · [Écuries](audits/assets/2.14.0-after/teams.jpg) · [Qualité 3D](audits/assets/2.14.0-after/options.jpg) · [Carénage détaché](audits/assets/2.14.0-after/impact.jpg)

[Revue de la 2.13.0](audits/2.13.0.md) · [Grilles des dix catégories](audits/2.13.0-grilles.md) · [Contrats de K-17](audits/assets/2.13.0-after/k17-list.jpg) · [Moteur touché](audits/assets/2.13.0-after/03-heat.jpg)

[Revue de la 2.12.0](audits/2.12.0.md) · [Pannes](audits/assets/2.12.0-after/02-panne.jpg) · [Atelier](audits/assets/2.12.0-after/05-atelier.jpg)

[Revue de la 2.11.0](audits/2.11.0.md) · [Banc et poussée](audits/assets/2.11.0-after/01-banc.jpg) · [Cockpit](audits/assets/2.11.0-after/08-cockpit.jpg)

[Revue de la 2.10.0](audits/2.10.0.md) · [Hangar](audits/assets/2.10.0-after/07-hangar.jpg) · [Pod en piste](audits/assets/2.10.0-after/14-course.jpg)

## Lecture rapide

### 2.26.0 · Éclat des circuits

[Les dix nouveautés](ECLAT_226.md) · [Armures et lavage](ARMURES_226.md) · [Appuis et glissières](APPUIS_226.md) · [Pilotes et tribunes](PILOTES_226.md)

Cinq suites supplémentaires couvrent les matériaux, les poses, les équipages, les lumières et le chargement à proximité. Les dix améliorations de cette version sont suivies séparément du dernier audit des 54 objectifs de Rivages. Les performances GPU doivent encore être mesurées sur appareils physiques.

### 2.25.0 · Ligue vivante

Le dernier audit global des 54 objectifs est celui de Rivages. Cette livraison ajoute quatre suites ciblées aux 98 existantes. Son suivi est distinct du pourcentage historique. Les essais logiciels ne suffisent pas à valider les objectifs de tests utilisateurs ou de matériel.

| Fonction | Preuve |
|---|---|
| Rues, classement urbain et records | [Huit quartiers et quatre haltes par quartier](../godot/tests/town_circuit_test.gd) |
| Appuis | [Comportement des catégories](../godot/tests/ground_response_test.gd) |
| Chronométrage, tribunes et neutralisation | [Essais à huit](../godot/tests/track_session_test.gd) |
| Gestion des boxes, radio et départ | [Vie des écuries](../godot/tests/league_life_test.gd) et [parcours de championnat](../godot/tests/weekend_test.gd) |

### 2.24.0 · Rivages

**46 objectifs acquis sur 54, soit 85,2 %.** Les six objectifs partiels et les deux ouverts restent visibles. Le nombre de courses augmente sans changer la définition des objectifs. La version réunit campagne, hangar à pied, Grand Tour et Terres libres. Les [mesures de Rivages](audits/2.24.0.md) distinguent les trajets simulés, les rendus et les vérifications sur navigateur.

| Évolution de la 2.24.0 | Critères | Contrôle |
|---|---|---|
| Accueil, atlas, invitations et atelier tactile | E01 H05 I01 | [480 liens et quatre formats](../tests/atlas_browser.py) et [lignes conseillées](../godot/tests/frontier_bearings_test.gd) |
| Six territoires reliés, navigation au sol et récit | A01 B03 E01 G01 | [Passages et reprise](../godot/tests/frontier_passage_test.gd) et [guidage](../godot/tests/frontier_navigation_test.gd) |
| Courses à embranchements, marées et douze raids | A02 B01 D01 D04 D06 | [480 variantes](audits/2.24.0-deltas.csv), [deux gués](audits/2.24.0-marees.csv) et [48 étapes](audits/2.24.0-raids.csv) |
| Atelier de spéciales, contre-la-montre et fantôme | A06 B04 G03 G05 | [Codes, records et adversaires](../godot/tests/frontier_roadbook_test.gd) |
| Escorte de fret et météo locale | A03 D04 H05 H06 | [60 missions](audits/2.24.0-escortes.csv) et [480 passages](audits/2.24.0-meteo.csv) |
| Tracés, affichage, primes et choix de catégorie | A02 D02 D05 E01 G06 | [32 tracés](../godot/tests/circuit_survey_test.gd), [960 chronos](audits/2.24.0-chronos.csv) et [dépassements](audits/2.24.0-depassements.csv) |
| Propulsion, faune, sol et ports | C02 F01 F02 F04 F06 | [Locomotion](../godot/tests/mecha_animation_test.gd), [album photo](../godot/tests/migration_test.gd) et [ports](../godot/tests/tour_ports_test.gd) |
| Clavier, double poussée, tactile et lisibilité | E03 H01 H02 H03 H04 | [Affectations et moteur gauche ou droit](../godot/tests/pilot_bindings_test.gd) et [affichages](../godot/tests/frontier_readability_test.gd) |
| Publication Web, durée d’image et préparation de la sortie | G04 I01 I02 I03 I04 I05 | [Vérifications et limites](QA_REPORT.md) |

### 2.23.0 · Grand Tour et Terres libres

La 2.23.0 rassemble deux branches parties de la 2.17.0. Les colonnes 2.18 à 2.22 suivent les versions Convois et Grand Tour. La colonne 2.23 intègre aussi les acquis documentés dans la [revue des Terres libres](audits/2.18.0.md). Les mesures archivées de la branche principale datent de cette revue.

**46 critères sur 54 sont acquis.** Les tests de la version commune figurent dans le [rapport](QA_REPORT.md).

| Évolution de la 2.23.0 | Critères | Contrôle |
|---|---|---|
| Circuits évolutifs | D01 D04 | [Parcours de vérification](../godot/tests/race_changes_test.gd) |
| Villes | E04 F02 | [Parcours de vérification](../godot/tests/dock_town_test.gd) |
| Épaves | E04 E05 | [Parcours de vérification](../godot/tests/salvage_test.gd) |
| Arrêts aux stands | A03 F02 | [Parcours de vérification](../godot/tests/pit_lane_test.gd) |
| Vaisseau | E04 F02 | [Parcours de vérification](../godot/tests/ship_walk_test.gd) |
| Championnat | B01 B05 | [Parcours de vérification](../godot/tests/weekend_test.gd) |
| Départage des Coupes et des raids, bilan par manche et retraite sans points | B01, B05, E02 | [Égalités, retrait, sauvegarde et reprise](../godot/tests/frontier_raid_test.gd) |
| Règlement et comparatif entre montage et grille | C04, C06, E03 | [Homologation, sélection et départ](../godot/tests/race_rules_test.gd) |
| Largeurs et dépassements en virage | D03, D04, D05 | [Deux sens latéraux, vues extérieure et intérieure](../godot/tests/passing_clearance_test.gd) |
| Chronos, primes et budget du hangar | A06, G05, G06 | [Trois profils de conduite](../godot/tests/trial_pace_test.gd) et [versements](../godot/tests/career_integrity_test.gd) |
| Commandes réaffectables | H01, H03 | [Clavier, axes, boutons et annulation](../godot/tests/pilot_bindings_test.gd) |
| Quatre territoires, vingt départs, itinéraires et Ruées | A02, A05, D01, D02, D06 | [Pilotage et permutations](../godot/tests/frontier_drive_test.gd) et [grilles](../godot/tests/frontier_pack_test.gd) |
| Portées, voies hautes, météo sous abri et enregistrements | F02, G01, G02 | [Sauts](../godot/tests/frontier_flight_test.gd), [traversées](../godot/tests/skyway_test.gd) et [galeries](../godot/tests/frontier_gallery_test.gd) |
| Courrier, relais et journal illustré | B03, E01, F04, F06, G03, G04 | [Douze missions, bonus et reprise d’écriture](../godot/tests/frontier_mail_test.gd) |
| Habitacles, empreintes, photo de terrain et son | F01, F03, H05, H06 | [Vue interne](../godot/tests/fps_presentation_test.gd), [traces](../godot/tests/surface_trails_test.gd), [studio](../godot/tests/frontier_photo_test.gd) et [sillages](../godot/tests/surface_wake_test.gd) |
| Chargement, rendu par secteurs et copie locale facultative | I01, I02, I03, I04 | [Banc de conduite](../godot/tests/frontier_tour_test.gd) et [rapport de qualification](audits/2.18.0.md) |

### 2.22.0 · Le Grand Tour

Ces ajouts étendent les critères existants. La grille de référence conserve 41 critères acquis sur 54.

| Évolution de la 2.22.0 | Critères | Contrôle |
|---|---|
| Circuits évolutifs | D01 D04 | [Parcours de vérification](../godot/tests/race_changes_test.gd) |
| Villes | E04 F02 | [Parcours de vérification](../godot/tests/dock_town_test.gd) |
| Épaves | E04 E05 | [Parcours de vérification](../godot/tests/salvage_test.gd) |
| Arrêts aux stands | A03 F02 | [Parcours de vérification](../godot/tests/pit_lane_test.gd) |
| Vaisseau | E04 F02 | [Parcours de vérification](../godot/tests/ship_walk_test.gd) |
| Championnat | B01 B05 | [Parcours de vérification](../godot/tests/weekend_test.gd) |

### 2.21.0 · Du quai à la piste

Ces évolutions prolongent des critères déjà acquis. Le niveau de preuve reste à 41 critères sur 54.

| Évolution de la 2.21.0 | Critères | Contrôle |
|---|---|---|
| Quartiers Est, comptoirs et belvédères | E04 F02 | [Accès par les quais](../godot/tests/dock_district_test.gd) |
| 32 courbes et 96 secteurs | D01 | [Tracés](../godot/tests/track_variants_test.gd) |
| Équipe et vitrine de bord | F02 | [Spécialistes](../godot/tests/dock_team_test.gd) |
| Invitations et prêts | F02 | [Confiance](../godot/tests/paddock_rivals_test.gd) |
| Essai A/B et débrief interactif | E04 E05 | [Transitions du paddock](../godot/tests/paddock_activity_test.gd) |

### 2.20.0 · Les huit escales

La grille conserve ses 41 critères acquis sur 54. Cette livraison approfondit les parcours et les interventions des équipes.

| Évolution de la 2.20.0 | Critères | Contrôle |
|---|---|---|
| Escales, tarifs, reconnaissance et sauvegarde | E04 E05 | [Navigation et stock](../godot/tests/dock_ports_test.gd) |
| Livraisons et routines de trois rivaux | F02 | [Équipes](../godot/tests/dock_life_test.gd) |
| Réparation du mécha en fin de course | F02 | [Interventions](../godot/tests/dock_repair_test.gd) |
| Ouverture des huit raccourcis | D01 | [Passages et archives](../godot/tests/shortcut_test.gd) |

### 2.19.0 · Hangar à pied

Quatre suites couvrent la visite et les trajectoires. La grille de référence reste à 41 critères acquis sur 54 en attendant de nouveaux essais sur appareils physiques et en conditions de diffusion.

| Évolution de la 2.19.0 | Critères | Contrôle |
|---|---|---|
| Quais, marche guidée, réglages et départ depuis une cabine | E04 | [132 trajets](../godot/tests/dock_walk_test.gd) |
| Chargement, mécanos et cabines | F02 | [Quatre navettes](../godot/tests/dock_ship_test.gd) |
| Pièces d’occasion et confirmation avant paiement | E05 | [Deux comptoirs](../godot/tests/dock_shop_test.gd) |
| Trajectoires, services et conseils des pilotes | D01 | [Huit secteurs](../godot/tests/track_lines_test.gd) |

### 2.18.0 · Les Convois libres

Les [huit missions](CONVOIS_LIBRES.md) étendent trois critères existants. Le bilan reste à 41 critères acquis sur 54. Les [propositions de conception](INSPIRATIONS_COURSE.md) sont exclues du calcul.

| Évolution de la 2.18.0 | Critères | Contrôle |
|---|---|---|
| Choix de route et de châssis, grand texte et confirmation | E01 | [Parcours du menu](../godot/tests/convoy_menu_test.gd) |
| Deux leviers du Pod, réparations, impacts et chrono aux portes | H01 | [Simulation du relais](../godot/tests/convoy_drive_test.gd) |
| Engagement, reprise et versement après écriture réussie | G03 | [Profils et plafonds](../godot/tests/convoy_season_test.gd) |

### 2.17.0 · Écuries en piste

**41 objectifs acquis sur 54 en 2.17.0, soit 75,9 %.** Les quatre ajouts approfondissent des critères déjà acquis. Dix objectifs restent partiels et trois ouverts. Cette proportion mesure la couverture de la bible.

| Évolution de la 2.17.0 | Critères | Contrôle |
|---|---|---|
| Visages, gestes de conduite, gants et postes distants | F02, F03 | [Présence des pilotes et coût des habitacles](../godot/tests/pilot_presence_test.gd) |
| Livrées numérotées et peintures | E04, F01 | [Marquages, impacts et réparations](../godot/tests/graphics_test.gd) |
| Six plans par châssis et comparaison des pièces | C02, C03, E04, G03 | [Coût, rechargement et annulation sur échec](../godot/tests/garage_plans_test.gd) |
| Sept embranchements supplémentaires | D06 | [Passages, récompenses et archives](../godot/tests/world_routes_test.gd) |

### 2.16.0 · Signatures de piste

**41 objectifs acquis sur 54 en 2.16.0, soit 75,9 %.** La jonction de la Fonderie valide D06. Dix objectifs restent partiels et trois ouverts. Cette proportion mesure les critères de la bible, sans préjuger de la préparation commerciale.

| Évolution de la 2.16.0 | Critères | Contrôle |
|---|---|---|
| Viaduc, raccourci et IA en course | D06 | [Essais des deux branches](../godot/tests/junction_test.gd) |
| Livrées, pièces, équipe de stand et sons moteur | E04, F01, F02, H05 | [Atelier et persistance](../godot/tests/workshop_style_test.gd) |
| État de surface, hydraulique et propulsion | F01, F02 | [Dix architectures et budget de géométrie](../godot/tests/works_test.gd) |
| Course complète, temps forts et mode photo | E01, G04 | [Relecture locale et retour à l’accueil](../godot/tests/director_test.gd) |
| Préparation graphique et distances | I04 | [Mesures Chrome, téléphones à vérifier](audits/2.16.0.md) |

### 2.15.0 · Nexus TV

**40 objectifs acquis sur 54 en 2.15.0, soit 74,1 %.** Les ajouts enrichissent des objectifs déjà acquis. Dix restent partiels et quatre ouverts. Les appels de course et le mode Éco demandent encore une vérification sur téléphones physiques.

| Évolution de la 2.15.0 | Critères | Contrôle |
|---|---|---|
| [Lumière et projections](../godot/tests/solar_light_test.gd) | D01, E03, H02 acquis. I04 partiel. | Trois ambiances fixes et un cycle. Le monde suit le temps de course. Les projections dépendent de la vitesse, du sol et du réglage graphique. |
| [Vie des circuits](../godot/tests/living_world_test.gd) | D01 et F02 acquis. | Public sur les huit grilles, navettes, quatre espèces et huit événements locaux. |
| [Hydraulique](../godot/tests/hydraulic_pack_test.gd) | C02, F01 et F02 acquis. | Deux ensembles indépendants sur chaque cadre. Réponse à la charge, éjection, remontage et protections de caméra. |
| [Nexus TV](../godot/tests/broadcast_test.gd) | A03, G03, H01 et H05 acquis. H06 partiel. | Quatre angles de reprise, trois vitesses, podium animé, commentaires et voix française selon appareil. Un retour au classement ne distribue pas une seconde prime. |
| [Intégration continue](../.github/workflows/quality.yml) | I01 et I02 acquis. | Quatre suites de contrôle supplémentaires. |

### 2.14.0 · Fronts stellaires

**40 objectifs acquis sur 54 en 2.14.0, soit 74,1 %.** Dix restent partiels et quatre ouverts. Le nouveau point vient de la carrière. Le profil conserve le contrat de rivalité et le premier titre dans chaque catégorie ouvre une prime de maîtrise. Les essais graphiques sur PC ne suffisent pas à valider les performances sur téléphone.

| Évolution de la 2.14.0 | Critères | Contrôle |
|---|---|---|
| [Écuries, sponsors et maîtrises](../godot/scripts/systems/league_season.gd) et [parcours de carrière](../godot/tests/career_season_test.gd) | B06 passe de partiel à acquis. E03 et G03 restent acquis. | Trois écuries, trois sponsors et un rival désigné. Après la signature, le premier titre de chaque catégorie rapporte 300 CR, soit 3 000 CR pour les dix maîtrises. La vérification distingue les primes uniques, le rejeu, la reprise et la restauration après une écriture refusée. |
| [Fronts météorologiques](../godot/scripts/visual/weather_front.gd), [nuages volumétriques](../godot/scripts/visual/cloud_volume.gdshader) et [événements de piste](../godot/tests/weather_front_test.gd) | D01, F06 et H05 restent acquis. H06 reste partiel. | Les huit tracés ont des conditions évolutives, y compris en orbite et sous l’eau. La lumière, le son et les indications de course suivent le front. Six mondes modifient aussi l’adhérence en compétition. Les nuages sont calculés par marche de rayons. La [planche de reliefs](../godot/assets/textures/openai/strata.png) réunit grès, glace, basalte et roche moussue. [Stratos](../godot/assets/textures/openai/stratos.png) habille les façades de la Couronne Tempête. Le mixage reste à écouter au casque et sur téléphone. |
| [Grilles avec météo](audits/2.14.0-grilles.md) et [distance de dépassement](../godot/tests/category_pack_test.gd) | D04 reste acquis et D05 partiel. | Sur les 80 grilles avec armes et avaries, les 640 pilotes terminent. Les impacts passent de 1 456 à 1 368 par rapport à la 2.13.0. Sur l’Arc Polaire, corriger la réaction du poursuivant ramène les impacts de l’Hexapode de 117 à 73. Les 20 grilles de trois tours donnent 160 arrivées sur 160, avec et sans objets. Les grands montages restent à tester dans les deux vues. |
| [Carénages détachables](../godot/scripts/mecha/breakaway_panel.gd) et [essais sur dix châssis](../godot/tests/breakaway_panel_test.gd) | E04 et F02 restent acquis. | Dès 60 % d’usure d’un flanc, le panneau peut se détacher, rebondir et disparaître en 1,65 s. La pièce reste visuelle, sans collision avec les concurrents. Aucun projectile dans la vue interne ou en mouvement réduit. Le banc et l’atelier permettent de contrôler le remontage. |
| [Qualité 3D](../godot/scripts/visual/render_quality.gd) et [comparaison du HUD](../godot/tests/render_quality_test.gd) | H02 reste acquis. H04 et I04 restent partiels. | Éco, Équilibré et Ultra fixent la résolution 3D à 70, 85 et 100 %. Auto change de palier en cas de charge soutenue. Le HUD isolé est identique pixel par pixel sous Windows en 1 280 × 720 et en 693 × 390 utiles dans une fenêtre de 844 × 390. |

Le [test de carrière](../godot/tests/career_season_test.gd) utilise des classements imposés pour vérifier les primes, puis pilote une manche complète à huit. Avec Forges IX, il obtient 5 250 CR de primes jusqu’au Grand Open, première maîtrise incluse, puis 2 700 CR pour les neuf autres maîtrises. Le [test graphique](../godot/tests/render_quality_test.gd) simule les durées des images pour vérifier les changements de palier. Les captures OpenGL sur Radeon RX 6800 XT contrôlent le rendu à deux tailles, sans mesurer la fluidité de trois manches.

Les [72 tours IA sans front météo](../godot/tests/ai_pace_test.gd) donnent 19,652 s en Recrue, 17,220 s en Pilote et 15,632 s en As. Aucun des 72 passages ne sort de la piste.

### Repères de la 2.13.0

**39 objectifs acquis sur 54 en 2.13.0, soit 72,2 %.** Onze restent partiels et quatre ouverts. Deux critères progressent sans modifier le score. Les premiers contrats de rivalité sont jouables et le chargement a fait l’objet de mesures sous Chrome sur PC. La maîtrise des dix catégories par contrat et la qualification sur téléphones restent à vérifier.

| Évolution de la 2.13.0 | Critères | Contrôle |
|---|---|---|
| [Les trois contrats de K-17](../godot/scripts/race/k17_contract.gd) et [leur validation](../godot/tests/k17_contract_test.gd) | B06 passe d’ouvert à partiel. E03 et G03 restent acquis. | Rétablir la propulsion à l’Arc Polaire, joindre deux relais au Cimetière Orbital, améliorer deux secteurs à la Couronne Tempête. Les trois premières réussites rapportent 600, 900 et 1 200 CR, soit 2 700 CR et la [teinte Givre](audits/assets/2.13.0-after/k17-frost.jpg). Le contrôle porte aussi sur le rechargement, l’échec d’écriture et le rejeu sans gain supplémentaire. |
| [Circulation à huit](../godot/tests/category_pack_test.gd) et [mesures par catégorie](audits/2.13.0-grilles.md) | D04 reste acquis et D05 partiel. | Les 80 grilles dédiées passent de 13 628 à 1 456 impacts en un tour. Les 640 pilotes IA terminent. Les 20 courses complémentaires de trois tours donnent 160 arrivées sur 160, avec et sans objets. Il reste à couvrir les grands montages dans les deux vues. |
| [Déformations latérales](../godot/scripts/mecha/impact_rig.gd) et [séquence de réparation](../godot/tests/impact_rig_test.gd) | E04 et F02 restent acquis. | Vérifications sur les dix châssis, en détail joueur et rival. Le banc et l’atelier de piste déclenchent la réparation. La [soudure](audits/assets/2.13.0-after/04-weld.jpg) fait partie de l’animation. |
| [Préparation du départ](../godot/scripts/race/race_controller.gd) et [mesures de chargement](audits/2.13.0.md) | I04 passe d’ouvert à partiel. A03 reste acquis. | La construction du circuit et des machines se fait par étapes avant le décompte Web. Les premiers intervalles entre images sous Chrome Windows ne couvrent pas la mémoire après trois manches ni les mesures sur Android et iOS. |

### Repères de la 2.12.0

**39 objectifs acquis sur 54 en 2.12.0, soit 72,2 %.** Neuf restent partiels et six ouverts. A05 progresse grâce aux 72 tours des trois profils IA sur huit circuits. La comparaison porte sur la difficulté en solo à matériel et graine identiques. La robustesse en peloton, avec objets et sur plusieurs graines, reste à contrôler.

| Évolution de la 2.12.0 | Critères | Contrôle |
|---|---|---|
| [Trois niveaux de pilotage](../godot/tests/ai_pace_test.gd) | A05 passe de partiel à acquis | Trois pilotes, trois niveaux et huit tracés. Les 24 comparaisons par pilote et monde suivent le même ordre. |
| [Avaries et ateliers](../godot/tests/drive_condition_test.gd) | A04, D04 et G05 | Chocs latéraux, drone, bouclier, assistance par voie, récupération des performances et records séparés après rechargement. |
| [Banc de pannes](../godot/tests/garage_preview_test.gd) et [effets moteurs](../godot/tests/drive_fx_test.gd) | E04, F02, F03 et H05 | Gauche et droite sous charge, chaleur et réparation, instruments et atténuation stéréo. Les essais physiques au casque et sur téléphone restent ouverts. |

### Repères de la 2.11.0

**38 objectifs acquis sur 54 en 2.11.0, soit 70,4 %.** Dix restent partiels et six ouverts. Les évolutions du hangar et du pilotage améliorent cinq objectifs déjà acquis. Le niveau de preuve exigé pour la performance sur téléphones reste inchangé.

| Évolution de la 2.11.0 | Critères | Contrôle |
|---|---|---|
| [Dix-huit modules articulés](../godot/scripts/mecha/module_dynamics.gd) et [moteurs indépendants](../godot/scripts/mecha/pod_dynamics.gd) | C03 et F02 | Impulsion d’un seul côté, charge thermique, activation du bouclier, IEM et arrêt en pause. |
| [Banc du hangar](../godot/scripts/ui/garage_bench.gd) | C05 et E04 | Dix commandes, inspection de chaque emplacement et retour au montage. Les essais préservent les crédits. |
| [Instruments de bord](../godot/scripts/ui/first_person_overlay.gd) | F03 | Les sept cockpits et trois sensoriums reçoivent les trois charges et les deux poussées. |

### Repères de la 2.10.0

**38 objectifs acquis sur 54 en 2.10.0, soit 70,4 %.** Deux critères progressent depuis la 2.9. Le contre-la-montre permet de suivre le fantôme de son meilleur essai et sépare désormais les records selon les conditions de course. Dix objectifs restent partiels et six restent ouverts.

| Apport de la 2.10.0 | Critère | Ce que couvre la preuve |
|---|---|---|
| [Fantôme personnel et trois secteurs par tour](../godot/scripts/race/time_trial_echo.gd) | A06 passe d’ouvert à acquis | Le [test du chrono](../godot/tests/time_trial_echo_test.gd) vérifie la restitution de trajectoire, l’écart à l’arrivée, le masquage près du joueur, l’absence de collision et le départ en solo si la trace est incompatible. |
| [Records par règlement](../godot/scripts/systems/save_system.gd) | G05 passe de partiel à acquis | Les références distinguent piste, mode, châssis, classe, tours, mouvement réduit, règlement et version de physique. Le test vérifie aussi le rechargement du profil et une nouvelle tentative après refus d’écriture. |
| [Podium des machines classées](../godot/scripts/ui/podium_stage.gd) et [effets de propulsion](../godot/scripts/mecha/exhaust_stream.gd) | A03 et F02 restent acquis | La présentation s’enrichit. La mesure des temps d’image sur appareils réels reste à effectuer au titre de I04. |
| [Comparaison de trajectoires du Pod](../godot/tests/cornering_test.gd) | D05 reste partiel | La correction de trajectoire fait gagner de 0,650 à 3,450 s par tour contrôlé. Les dépassements en trafic restent à mesurer. |
| [Météo des huit mondes](../godot/scripts/visual/race_atmosphere.gd) et [décors de piste](../godot/scripts/visual/scenery_fabrication.gd) | D01 reste acquis | Les effets sont atténués en vue interne et absents en mouvement réduit. Le contrôle de lisibilité sur appareil physique reste à mener pour H04. |

La suite Godot du fantôme a réussi avec des pas de simulation regroupés pour représenter 30, 60 et 120 Hz. Elle ne mesure pas la fluidité du rendu à ces fréquences. La démonstration de K-17 et les contrats de rivalité restent des propositions.

### Étapes précédentes

La 2.8.0 a fait passer le bilan de 24 à 36 objectifs acquis sur 54 avec les menus, l’atelier, les illustrations, les achats et les règles. La 2.9.0 a conservé ce résultat en améliorant la lecture de la course.

| Apport de la 2.9.0 | Critères concernés | Limite de la preuve |
|---|---|---|
| [Huit panoramas, revêtement et signalétique des murs](../godot/scripts/visual/circuit_presentation.gd) | D01, D04 et F06 | Les mondes et les volumes existaient déjà. Les dépassements en virage du critère D05 demandent encore des essais dynamiques. |
| [Vue extérieure dans les virages](../godot/scripts/race/race_controller.gd) et [affichage de course](../godot/scripts/ui/race_hud.gd) | F03 et H04 | L’aide à la lecture ne suffit pas à valider le parcours sur téléphones physiques. |
| [Aperçu de l’atelier](../godot/scripts/ui/garage_preview.gd) et [feux arrière et poussée](../godot/tests/mecha_animation_test.gd) | E04, F01 et F02 | Les détails enrichissent des critères acquis depuis la 2.8 ou avant. Le test de prise en main E06 reste à mener. |

[Accueil 2.8](audits/assets/2.8.0-after/01-accueil.jpg) · [Montage 2.8](audits/assets/2.8.0-after/08-montage.jpg) · [Examiner le parcours de navigation](../godot/tests/menu_flow_test.gd)

<!-- progress:start -->
| Axe | Objectifs | Acquis 2.7 | Acquis 2.8 | Acquis 2.9 | Acquis 2.10 | Acquis 2.11 | Acquis 2.12 | Acquis 2.13 | Acquis 2.14 | Acquis 2.15 | Acquis 2.16 | Acquis 2.17 | Acquis 2.18 | Acquis 2.19 | Acquis 2.20 | Acquis 2.21 | Acquis 2.22 | Acquis 2.23 | Acquis 2.24 | Partiels 2.24 | Ouverts 2.24 | Couverture 2.24 | Écart depuis 2.7 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Course et adversaires | 6 | 4 | 4 | 4 | 5 | 5 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 0 | 0 | 100,0 % | +2 |
| Saison et carrière | 6 | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 6 | 6 | 0 | 0 | 100,0 % | +3 |
| Châssis et préparation | 6 | 4 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 6 | 6 | 0 | 0 | 100,0 % | +2 |
| Circuits et physique | 6 | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 6 | 6 | 0 | 0 | 100,0 % | +3 |
| Menus et hangar | 6 | 0 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 0 | 1 | 83,3 % | +5 |
| Image et animation | 6 | 3 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 0 | 0 | 100,0 % | +3 |
| Profil et économie | 6 | 2 | 3 | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 5 | 5 | 1 | 0 | 83,3 % | +3 |
| Accessibilité, mobile et son | 6 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 4 | 4 | 2 | 0 | 66,7 % | +1 |
| Validation et diffusion | 6 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 3 | 1 | 33,3 % | 0 |
| **Ensemble** | 54 | 24 | 36 | 36 | 38 | 38 | 39 | 39 | 40 | 40 | 41 | 41 | 41 | 41 | 41 | 41 | 41 | 46 | 46 | 6 | 2 | 85,2 % | +22 |
<!-- progress:end -->

La comparaison applique **la même grille aux versions comparées**. Les lignes sont de taille variable. La couverture compte les critères acquis à poids égal. Un critère partiellement rempli ne rapporte aucun point. Le résultat ne mesure ni les heures de production ni une probabilité de sortie commerciale. Par exemple, un défaut de sauvegarde sur une plateforme peut empêcher la sortie quel que soit le total.

| État | Condition |
|---|---|
| Acquis | L’objectif limité à ce qui est écrit dans la ligne est présent et traçable dans les sources, les ressources ou le test indiqué. |
| Partiel | Une base existe. La dernière colonne précise une lacune de réalisation ou de validation. |
| Ouvert | Le livrable reste à réaliser ou sa preuve n’a pas été trouvée. |

## Contenu mesurable

| Élément | 2.7.0 | 2.8.0 | 2.9.0 | 2.10.0 | 2.11.0 | 2.12.0 | 2.13.0 | 2.14.0 | 2.15.0 | 2.16.0 | 2.17.0 | 2.18.0 | 2.19.0 | 2.20.0 | 2.21.0 | 2.22.0 | 2.23.0 | 2.24.0 | Unité de comptage |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Catégories et cadres | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | Un cadre par catégorie |
| Configurations locomotrices | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 500 | 10 cadres × 10 technologies × 5 montages |
| Modules | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 6 choix dans chacun des 3 emplacements |
| Circuits | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | Mondes de référence du catalogue |
| Championnats | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 11 | 10 Coupes dédiées et 1 Grand Open |
| Vues internes | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 7 cockpits et 3 sensoriums |
| PNG du manifeste OpenAI | 21 | 32 | 36 | 36 | 36 | 36 | 36 | 38 | 38 | 38 | 38 | 38 | 38 | 38 | 38 | 38 | 60 | 80 | 20 ajouts depuis la réunion, dont la couverture, le fret, le terrain et la faune |
| Découpes d’interface | 0 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 35 | 59 | 89 | 35 fiches de Ligue, 36 archives, 6 portraits, 6 espèces et 6 cargos |
| Panoramas en course | 0 | 0 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 4 bandes par planche de ciel, deux planches |
| Temps intermédiaires par tour | 0 | 0 | 0 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | Passages enregistrés au tiers, aux deux tiers et à la ligne |
| Traces personnelles archivées | 0 | 0 | 0 | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | 16 max. | Une par condition de course, dans la limite de la taille des données |
| Modules à pivots indépendants | — | — | — | — | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | Chaque option essayée sur deux niveaux de détail |
| Commandes du banc | 0 | 0 | 0 | 0 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | Hors cycle et arrêt |
| Mesures du banc et du cockpit | 0 | 0 | 0 | 0 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | Trois emplacements et deux côtés de propulsion |
| Ateliers de piste | 0 | 0 | 0 | 0 | 0 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | 16 | Deux zones par tracé quand les avaries sont actives |
| Commandes de panne | 0 | 0 | 0 | 0 | 0 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | Deux chocs, plein gaz, relâcher, croisière et réparation |
| Tours de comparaison IA | — | — | — | — | — | 72 | 72 | 72 | 72 | 72 | 72 | — | — | — | — | — | — | — | 3 pilotes × 3 difficultés × 8 mondes, graine 733, sans front météo |
| Contrats de K-17 | 0 | 0 | 0 | 0 | 0 | 0 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | Trois missions sur trois circuits et trois châssis |
| Grilles IA d’un tour comparées sur les huit mondes | — | — | — | — | — | — | 80 | 80 | 80 | — | 80 | — | — | — | — | — | — | — | 10 châssis × 8 circuits, 8 pilotes par grille |
| Écuries et sponsors à choisir | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | 3 + 3 | Une écurie et un sponsor par contrat signé |
| Primes de maîtrise | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | Une par Coupe dédiée après signature |
| Profils météo évolutifs | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | Un scénario par circuit |
| Modes de qualité 3D | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Auto et trois niveaux fixes |
| Angles de rediffusion | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Poursuite, face, vue aérienne et côté |
| Réglages du soleil | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Cycle, jour, couchant et nuit |
| Espèces animées | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 10 | Quatre familles sur circuit et six espèces à photographier dans les Terres libres |
| Profils par élément | — | — | — | — | — | — | — | — | — | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Coque, réacteur, mobilité et auxiliaire |
| Livrées | — | — | — | — | — | — | — | — | — | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | Finition unie comprise |
| Signatures du moteur | — | — | — | — | — | — | — | — | — | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | 6 + 6 | Six jets et six timbres indépendants |
| Personnages du pilote | — | — | — | — | — | — | — | — | — | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | Deux humains et quatre espèces extrasolaires |
| Tenues | — | — | — | — | — | — | — | — | — | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | 4 + 4 | Pilote et équipe de stand |
| Circuits à embranchement | — | — | — | — | — | — | — | — | — | 1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | Mondes avec bifurcation |
| Archives de course | — | — | — | — | — | — | — | — | — | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | Dernière intégrale sur cet appareil |
| Plans par châssis | — | — | — | — | — | — | — | — | — | — | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | Soixante emplacements locaux au total |
| Marquages | — | — | — | — | — | — | — | — | — | — | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | 7 + 3 + 100 | Emblèmes, sponsors et numéros de 00 à 99 |
| Finitions et accents | — | — | — | — | — | — | — | — | — | — | 6 + 8 | 6 + 8 | 6 + 8 | 6 + 8 | 6 + 8 | 6 + 8 | 6 + 8 | 6 + 8 | Finition de série comprise |
| Alternances de service inédites | — | — | — | — | — | — | — | — | — | — | 7 | — | — | — | — | — | — | — | Une par nouveau secteur à deux voies |
| Missions de convoi | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | Quatre étapes par tournée, variante après une victoire |
| Pièces de tournée | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | Trois emportées en finale, hors modules du hangar |
| Navettes visitables à pied | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 4 | 4 | 4 | 4 | Soute, poste technique et cabine |
| Comptoirs physiques | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 2 | 2 | 2 | 2 | Neuf et récupération |
| Lignes de vitesse | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | 8 | 8 | 8 | Un secteur par tracé en course avec adversaires |
| Escales régionales | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | 8 | 8 | Huit concessions sur le plan commun |
| Secteurs de reconnaissance | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 24 | 96 | 96 | 96 | 96 | Trois secteurs par tracé |
| Grilles destructibles | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 32 | 32 | 32 | 32 | Une par tracé |
| Variantes supplémentaires | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 24 | 24 | 24 | 24 | Trois en plus du tracé principal sur chaque monde |
| Spécialistes de bord | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 6 | 6 | 6 | 6 | Deux en service à la fois |
| Belvédères | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | 8 | Un par escale |
| Villes à pied | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | Quartiers reliés aux quais |
| Épaves de collection | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | Une série par monde |
| Coques du vaisseau | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 3 | 3 | 3 | Modèles du chantier naval |
| Services au stand | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 3 | 3 | 3 | Refroidissement, propulsion et révision |
| Week-ends du Grand Tour | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8 | 8 | 8 | Manches distinctes des coupes |
| Territoires ouverts | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 4 | 6 | Kharis, Nacre, Vesper, Silex, Orée et Ione, 1,92 km de côté chacun |
| Sprints en terrain libre | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 16 | 24 | Quatre itinéraires distincts par territoire |
| Ruées | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 4 | 6 | Quatre signaux, 24 ordres par épreuve |
| Raids | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 5 | 12 | Quatre manches par série, dix catégories dédiées |
| Relais illustrés | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 24 | 36 | Six sites avec archive par territoire |
| Missions de courrier | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 12 | 18 | Trois colis par monde, chacun avec un sceau facultatif |
| Tremplins | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 24 | 36 | Six records de portée par territoire |
| Voies hautes | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 16 | 24 | Quatre tracés bidirectionnels par territoire |
| Galeries | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 8 | 12 | Deux abris par territoire |
| Ouvrages animés | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 21 | 31 | Arches, aqueducs, viaducs, portiques, téléphériques et collecteurs |
| Grilles IA à trois tours | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 80 | 320 | 8 circuits × 4 tracés × 10 cadres, objets et avaries |
| Grilles de terrain | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 208 | 378 | 360 dédiées et 18 mixtes explicites |
| Commandes réaffectables | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 11 | 14 | Clavier et manette, moteurs gauche et droit, arrêt au stand |
| Styles de trace | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 5 | 5 | Selon la famille et le sol |
| Plans photo en exploration | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 5 | 6 | Libre, portrait, flanc, envol, panorama et faune |
| Tracés chronométrés | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 32 | Une cible et une trace par catégorie et variante |
| Deltas | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 6 | Trois bifurcations à deux choix, huit itinéraires dans chaque course |
| Modèles de spéciales | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 18 | Trois codes modifiables par territoire, 4 à 15 points |
| Grilles de spéciales | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 198 | 180 dédiées et 18 parcours inversés mixtes |
| Escortes | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 6 | Trois porteurs à suivre par contrat |
| Passages entre territoires | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 9 | Dix-huit portails pour neuf liaisons dans les deux sens |
| Chapitres de La treizième place | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 6 | Une archive et une traversée à réunir par chapitre |
| Espèces du carnet | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 6 | Dix-huit étoiles et deux peintures de collection |
| Défis météo | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 24 | Quatre points par territoire, or entre 190 et 210 km/h |
| Gués à marée | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | 2 | Nacre, cycle de 28 s et contournement par la berge |

Un tiret indique qu’aucun nouveau relevé comparable n’est présenté pour la version. Les **80 PNG** sont les fichiers physiques du manifeste OpenAI. Les **89 découpes d’interface** et **8 panoramas** désignent des régions de ces fichiers. Chaque circuit a désormais une vignette de sélection et un horizon en course.

## Méthode de mise à jour

1. Modifier seulement l’état justifié par l’évolution du jeu. Conserver l’identifiant, les colonnes historiques et une preuve locale. Scinder une ligne seulement si les versions antérieures sont réévaluées sur le même périmètre.
2. Exécuter `node tools/progress.mjs --write` pour actualiser la synthèse et le tableau interactif, puis `node tools/progress.mjs` pour contrôler les deux documents. Les deux commandes s’exécutent à la racine du dépôt sans dépendance supplémentaire.
3. Vérifier séparément les scénarios Godot, la présentation et les parcours sur appareils. L’outil contrôle les références de fichiers, les identifiants des planches, les dimensions et empreintes des PNG, puis recompte les décisions humaines. Il ne valide ni le ressenti de conduite ni un déploiement.

## Prochaines décisions

1. **Téléphones** — comparer Auto et Éco sur les mêmes trois manches, relever les temps d’image, la mémoire et l’échauffement, puis reprendre une Coupe sur profil neuf et migré. Vérifier la visée, le double accélérateur et le cadrage au casque et au haut-parleur.
2. **Premiers joueurs** — faire essayer la course, les variantes et la création d’une spéciale à cinq personnes sur profil vierge. Observer les erreurs de navigation avant d’ajouter des indications.
3. **Carrière** — relier les résultats en terrain libre au calendrier de l’écurie. Comparer les temps humains aux 960 chronos mesurés avant de changer les primes.
4. **Présentation** — valider la fiche, les crédits et les captures de chaque plateforme avant toute décision de mise en boutique.

## Grille détaillée

Chaque lien renvoie à un point d’entrée pour reproduire ou examiner la décision. Les renvois aux paragraphes suivent la numérotation de la bible.

### A. Course et adversaires

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A01 | Les quatre modes se terminent avec un résultat cohérent avec leur règle | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Départ et verdict par mode](../godot/tests/runtime_flow_test.gd) |
| A02 | Grille dédiée par défaut, Open explicite, rejet d’une catégorie incohérente | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Politique de grille et normalisation](../godot/tests/race_category_test.gd) |
| A03 | Briefing, décompte, faux départ, pause et présentation d’arrivée | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Préparation du départ, caméra de grille et feux](../godot/scripts/race/race_controller.gd) |
| A04 | Huit objets jouables, ciblage et effets pour le joueur et les IA | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Systèmes et décisions des rivaux](../godot/tests/gameplay_safety_test.gd) |
| A05 | Trois difficultés et profils IA avec preuve d’écarts cohérents sur les huit mondes | Partiel | Partiel | Partiel | Partiel | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Trois profils, huit circuits, 72 temps et neuf réactions aux avaries](../godot/tests/ai_pace_test.gd) |
| A06 | Chrono avec fantôme local compatible, temps de secteur et reprise après version incompatible | Ouvert | Ouvert | Ouvert | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Chronos par tracé et fantôme](../godot/tests/time_trial_echo_test.gd) et [trace de spéciale](../godot/scripts/race/frontier_echo.gd) |

### B. Saison et carrière

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| B01 | Dix Coupes dédiées de quatre manches et un Grand Open de huit | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Calendriers et finale](../godot/scripts/data/game_database.gd) |
| B02 | Qualification après une Coupe, reprise du plateau et classement cumulé | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Conditions d’accès et continuité](../godot/tests/narrative_progression_test.gd) |
| B03 | Introduction, huit entrées de Codex et trois issues selon le champion | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Voir aussi le Codex et le bilan de saison](../godot/scripts/data/race_broadcast.gd) |
| B04 | Chrono solo sans victoire, podium ou multiplicateur de difficulté IA | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Contrôles des compteurs, du gain et du record](../godot/tests/career_integrity_test.gd) |
| B05 | Départage sportif annoncé avant le départ et bilan détaillé | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Acquis | Acquis | [Ordre de départage](../godot/scripts/systems/league_table.gd) et [reprise après égalité](../godot/tests/frontier_raid_test.gd) |
| B06 | Contrats de rivalité persistants et récompenses de maîtrise par catégorie | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Trois rivalités, contrat de sponsor et dix primes de maîtrise enregistrées](../godot/tests/career_season_test.gd) |

### C. Châssis et préparation

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| C01 | Dix cadres avec dix profils de conduite distincts | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Réponse des commandes et paramètres](../godot/tests/race_category_test.gd) |
| C02 | Cinquante configurations modulaires par cadre avec géométrie et statistiques | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Dix technologies et cinq montages](../godot/tests/locomotion_catalog_test.gd) |
| C03 | Dix-huit modules en trois emplacements et quatre familles d’améliorations | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Essai des dix-huit pièces sur deux niveaux de détail](../godot/tests/module_dynamics_test.gd) |
| C04 | Montage de repli autorisé pour les 500 combinaisons dans les trois classes | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Exception du montage constructeur du Pod](../godot/tests/career_integrity_test.gd) |
| C05 | Coût, comparaison et prévisualisation 3D avant achat | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Aperçu, achat et inspection avant validation](../godot/tests/garage_preview_test.gd) |
| C06 | Choix du règlement avec détail de chaque pièce conservée ou remplacée avant le départ | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Acquis | Acquis | [Comparatif de huit lignes et vérification sur la grille](../godot/tests/race_rules_test.gd) |

### D. Circuits et physique

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| D01 | Huit tracés avec adhérence, identité visuelle et deux risques par monde | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Huit événements météo, variations d’adhérence et signalement en piste](../godot/tests/weather_front_test.gd) |
| D02 | Longueurs indiquées sur les huit fiches conformes à l’axe réellement parcouru | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Mesure de la courbe au mètre](../godot/tests/career_integrity_test.gd) |
| D03 | Largeur minimale de 35 m et départ en quatre rangées de deux | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Contrat de gabarit et de dégagement](../godot/scripts/world/track_safety.gd) |
| D04 | Volumes de collision, zones de danger par voie et anticipation par l’IA | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Marge de dépassement, trafic côte à côte et accès aux ateliers](../godot/tests/category_pack_test.gd) |
| D05 | Dépassements vérifiés pour tous les grands montages dans les virages et les deux vues | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Acquis | Acquis | [25 600 passages simulés sur 32 tracés, deux vues et deux sens](../docs/audits/2.24.0-depassements.csv) |
| D06 | Itinéraire alternatif homologué avec jonction, IA et décompte des tours | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Bifurcation des circuits](../godot/tests/world_routes_test.gd) et [huit chemins par Delta](../godot/tests/frontier_delta_test.gd) |

### E. Menus et hangar

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E01 | Accueil autonome et navigation séparée mode, catégorie, circuit puis départ | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Choix du tracé, relevé et briefing distincts](../godot/tests/circuit_survey_test.gd) et [menus des territoires](../godot/tests/frontier_flow_test.gd) |
| E02 | Reprise de la Coupe depuis l’accueil et confirmation avant de la remplacer | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Écrans de reprise et de confirmation](../godot/scripts/ui/main_menu.gd) |
| E03 | Pages carrière, son, accessibilité et guide des commandes | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Écuries, sponsors, contrats K-17 et réglages de qualité 3D](../godot/scripts/ui/main_menu.gd) |
| E04 | Hangar plein écran, tiroirs refermables et second niveau de détail | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Banc du hangar, perte d’un carénage et retour en atelier](../godot/tests/breakaway_panel_test.gd) |
| E05 | Confirmation avant dépense et protection du brouillon à la sortie | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Validation ou annulation](../godot/scripts/ui/garage.gd) |
| E06 | Parcours de première prise en main validé par cinq joueurs sur profil vierge | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Observer les hésitations et les erreurs du §3 |

### F. Image et animation

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| F01 | Profils de coque détaillés, compresseurs et matériaux distincts des vérins, optiques et surfaces chaudes | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Contrôler aussi les matériaux au §8](../godot/scripts/visual/aero_mesh.gd) |
| F02 | Animations des architectures et activité des quatre mécanos du hangar | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Recul, articulations et bandes de chenilles](../godot/tests/mecha_animation_test.gd) et [escales](../godot/tests/tour_ports_test.gd) |
| F03 | Sept habitacles, trois sensoriums et transition TPS/FPS liée au départ | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Mesures et impacts dans les dix vues internes](../godot/tests/fps_presentation_test.gd) |
| F04 | Illustration d’accueil et visuels dédiés aux dix catégories et huit tracés | Ouvert | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Identifiants et découpes des planches](../godot/scripts/ui/league_art.gd) |
| F05 | Neuf portraits et huit pictogrammes d’objet raccordés au Codex et au HUD selon leur usage | Ouvert | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Portraits dans le Codex et objets aussi en course](../godot/scripts/ui/codex_screen.gd) |
| F06 | Origine, dimensions, empreintes et usages des PNG documentés | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Manifeste des 80 images, empreintes et usages](../godot/assets/textures/openai/manifest.json) |

### G. Profil et économie

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| G01 | Migration des anciennes Coupes et profils vers le format courant | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Profil v6 et schéma de Coupe v4](../godot/scripts/systems/save_system.gd) |
| G02 | Écriture temporaire, secours et isolement d’un fichier illisible | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Ordre de récupération local](../godot/scripts/systems/save_system.gd) |
| G03 | Retour au solde et au profil précédents avant le signal d’échec d’écriture | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Échec de signature, restauration des primes et nouvelle tentative sans double versement](../godot/tests/career_season_test.gd) |
| G04 | Reprise de manche et de réglages vérifiée après fermeture sur le Web public et mobile | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Sauvegarde des raids](../godot/tests/frontier_raid_test.gd) et [voyages](../godot/tests/frontier_passage_test.gd). Reste la matrice Web public et mobile. |
| G05 | Records séparés par piste, mode, classe, aides et version de physique | Partiel | Partiel | Partiel | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Conditions de comparaison et archivage](../godot/scripts/race/time_trial_echo.gd) |
| G06 | Références chrono, prix et gains par minute calibrés sur des courses mesurées | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Acquis | Acquis | [960 chronos](../docs/audits/2.24.0-chronos.csv), [320 grilles de circuit](../docs/audits/2.24.0-circuits.csv), [378 grilles de terrain](../docs/audits/2.24.0-grilles.csv) et [barème](../godot/scripts/systems/race_purse.gd) |

### H. Accessibilité, mobile et son

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| H01 | Clavier, manette et commandes tactiles intégrés en course | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Entrées et actions de course](../godot/scripts/input/mobile_touch_controls.gd) |
| H02 | Contraste renforcé, grands textes et réduction des animations disponibles | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Grands textes, contrastes et 336 affichages](../godot/tests/frontier_readability_test.gd) |
| H03 | Réaffectation persistante des commandes et détection des conflits | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Acquis | Acquis | [Quatorze commandes, conflits, réinitialisation et migration](../godot/tests/pilot_bindings_test.gd) |
| H04 | Parcours intégral grands textes, contraste et mouvement réduit sur appareils physiques | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Options vérifiées en paysage sur PC. Parcours sur appareils physiques à compléter](../godot/tests/render_quality_test.gd) |
| H05 | Moteur sonore, événements et activation audio Web après interaction | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Moteurs, impacts et événements météo en course](../godot/scripts/audio/audio_director.gd) |
| H06 | Signature sonore de chaque monde et mixage validé au casque et sur téléphone | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Quatorze ambiances de contact et six vents stéréo](../godot/tests/surface_wake_test.gd). Restent les écoutes physiques. |

### I. Validation et diffusion

| ID | Critère | 2.7 | 2.8 | 2.9 | 2.10 | 2.11 | 2.12 | 2.13 | 2.14 | 2.15 | 2.16 | 2.17 | 2.18 | 2.19 | 2.20 | 2.21 | 2.22 | 2.23 | 2.24 | Preuve et portée |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| I01 | Suites de régression Godot référencées dans l’intégration continue | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Contrôle de la liste des scripts, exécution séparée](../.github/workflows/quality.yml) |
| I02 | Export Web contrôlé et procédure de vérification du contenu versionné | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | Acquis | [Présence du processus, qualification à répéter par version](../docs/QA_REPORT.md) |
| I03 | Parcours réel complet après déploiement, reprise hors ligne et retour de version testés | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Copie locale vérifiée dans Chrome avec mise à jour défectueuse](../docs/audits/2.18.0.md). Le retour de version sur le service public reste à qualifier. · [Conserver URL, version, captures et incident de reprise simulé](../docs/QA_REPORT.md) |
| I04 | Temps d’image et mémoire mesurés sur PC, Android et iOS après trois manches | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Six départs à huit sur RX 6800 XT](../docs/audits/2.24.0.md). Mesures sur Android et iOS à réaliser. |
| I05 | Langues de sortie testées, crédits, licences et dossier boutique revus ensemble | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | Partiel | [Crédits et origines des images](../CREDITS.md). Validation finale sur les plateformes à faire. |
| I06 | Enquête de satisfaction, incidents bloquants classés et décision de sortie tracée sur la version finale | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Ouvert | Établir le bilan de sortie par plateforme |
