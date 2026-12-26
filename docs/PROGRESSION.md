# Progression de MECHA OVERDRIVE — Circuit Zero

[Ouvrir le tableau interactif](progression.html) · [Lire la bible du jeu](BIBLE_DU_JEU.md) · [Retrouver le socle historique](GAME_DESIGN_DOCUMENT.md)

**Périmètre.** Jeu solo Godot 3D. Le point de comparaison est la [version 2.7.0](https://github.com/darknigthmare/mecha-overdrive/commit/64f1c4d) et sa [qualification](https://github.com/darknigthmare/mecha-overdrive/commit/e7f4952). La colonne 2.8 évalue les sources de la version de travail 2.8.0. Les résultats d’exécution et de diffusion de chaque version se lisent séparément dans le [rapport QA](QA_REPORT.md). Le jeu Canvas historique ne contribue pas aux compteurs.

## Lecture rapide

Les progrès concernent surtout les menus, la compréhension du hangar, les illustrations, la fiabilité des achats et la cohérence des règles. Les essais sur téléphones, l’équilibre de l’économie et la préparation de la diffusion restent les principales inconnues.

[Voir l’accueil](audits/assets/2.8.0-after/01-accueil.jpg) · [Comparer un montage](audits/assets/2.8.0-after/08-montage.jpg) · [Examiner le parcours de navigation](../godot/tests/menu_flow_test.gd)

<!-- progress:start -->
| Axe | Objectifs | Acquis 2.7 | Acquis 2.8 | Partiels 2.8 | Ouverts 2.8 | Couverture 2.8 | Écart acquis |
|---|---:|---:|---:|---:|---:|---:|---:|
| Course et adversaires | 6 | 4 | 4 | 1 | 1 | 66,7 % | 0 |
| Saison et carrière | 6 | 3 | 4 | 1 | 1 | 66,7 % | +1 |
| Châssis et préparation | 6 | 4 | 5 | 1 | 0 | 83,3 % | +1 |
| Circuits et physique | 6 | 3 | 4 | 1 | 1 | 66,7 % | +1 |
| Menus et hangar | 6 | 0 | 5 | 0 | 1 | 83,3 % | +5 |
| Image et animation | 6 | 3 | 6 | 0 | 0 | 100,0 % | +3 |
| Profil et économie | 6 | 2 | 3 | 3 | 0 | 50,0 % | +1 |
| Accessibilité, mobile et son | 6 | 3 | 3 | 2 | 1 | 50,0 % | 0 |
| Validation et diffusion | 6 | 2 | 2 | 2 | 2 | 33,3 % | 0 |
| **Ensemble** | 54 | 24 | 36 | 11 | 7 | 66,7 % | +12 |
<!-- progress:end -->

La comparaison applique **la même grille aux deux versions**. Les lignes sont de taille variable. La couverture compte les critères acquis à poids égal. Un critère partiellement rempli ne rapporte aucun point. Le résultat ne mesure ni les heures de production ni une probabilité de sortie commerciale. Par exemple, un défaut de sauvegarde sur une plateforme peut empêcher la sortie quel que soit le total.

| État | Condition |
|---|---|
| Acquis | L’objectif limité à ce qui est écrit dans la ligne est présent et traçable dans les sources, les ressources ou le test indiqué. |
| Partiel | Une base existe. La dernière colonne précise une lacune de réalisation ou de validation. |
| Ouvert | Le livrable reste à réaliser ou sa preuve n’a pas été trouvée. |

## Contenu mesurable

| Élément | 2.7.0 | 2.8.0 | Unité de comptage |
|---|---:|---:|---|
| Catégories et cadres | 10 | 10 | Un cadre par catégorie |
| Configurations locomotrices | 500 | 500 | 10 cadres × 10 technologies × 5 montages |
| Modules | 18 | 18 | 6 choix dans chacun des 3 emplacements |
| Circuits | 8 | 8 | Tracés distincts, longueurs mesurées à présent |
| Championnats | 11 | 11 | 10 Coupes dédiées et 1 Grand Open |
| Vues internes | 10 | 10 | 7 cockpits et 3 sensoriums |
| PNG du manifeste OpenAI | 21 | 32 | 4 matériaux, 1 accueil et 6 planches supplémentaires |
| Découpes de ces six nouvelles planches | 0 | 35 | 10 catégories, 8 mondes, 9 pilotes et 8 objets |

Les images existent à deux niveaux. Le manifeste dénombre les fichiers PNG physiques. Les sprites et vignettes sont des régions affichées à partir des planches. Un total de 67 fichiers serait donc erroné.

## Méthode de mise à jour

1. Modifier seulement l’état justifié par l’évolution du jeu. Conserver l’identifiant, la colonne historique et une preuve locale. Scinder une ligne seulement si les versions antérieures sont réévaluées sur le même périmètre.
2. Exécuter `node tools/progress.mjs --write` pour actualiser la synthèse et le tableau interactif, puis `node tools/progress.mjs` pour contrôler les deux documents. Les deux commandes s’exécutent à la racine du dépôt sans dépendance supplémentaire.
3. Vérifier séparément les scénarios Godot, la présentation et les parcours sur appareils. L’outil contrôle les références de fichiers, les identifiants des planches, les dimensions et empreintes des PNG, puis recompte les décisions humaines. Il ne valide ni le ressenti de conduite ni un déploiement.

## Prochaines décisions

1. **Avant diffusion** — sur profil vierge puis migré, refaire une Coupe avec fermeture et reprise sur les builds publics PC et mobiles. Publier les temps d’image et mesurer le chargement à froid, le retour atelier et la consommation mémoire avec les nouveaux matériaux.
2. **Avant de modifier les récompenses** — comparer les temps réels par circuit, catégorie et difficulté. Les huit tours unitaires ne totalisent que 7,52 km. Le barème du chrono et l’intervalle des éliminations doivent être évalués ensemble avec la durée des manches.
3. **Prochaine fonctionnalité jouable** — bâtir le fantôme local de K-17 sur l’Arc Polaire. Les intermédiaires et la conservation du meilleur passage permettront ensuite de concevoir les contrats du carnet.
4. **Prochaine piste** — essayer la bifurcation de la Cale renversée avec les plus grands montages et les rivaux avant de produire ses décors définitifs.

## Grille détaillée

Chaque lien renvoie à un point d’entrée pour reproduire ou examiner la décision. Les renvois aux paragraphes suivent la numérotation de la bible.

### A. Course et adversaires

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| A01 | Les quatre modes se terminent avec un résultat cohérent avec leur règle | Acquis | Acquis | [Départ et verdict par mode](../godot/tests/runtime_flow_test.gd) |
| A02 | Grille dédiée par défaut, Open explicite, rejet d’une catégorie incohérente | Acquis | Acquis | [Politique de grille et normalisation](../godot/tests/race_category_test.gd) |
| A03 | Briefing, décompte, faux départ, pause et présentation d’arrivée | Acquis | Acquis | [Séquence du contrôleur](../godot/scripts/race/race_controller.gd) |
| A04 | Huit objets jouables, ciblage et effets pour le joueur et les IA | Acquis | Acquis | [Systèmes et décisions des rivaux](../godot/tests/gameplay_safety_test.gd) |
| A05 | Trois difficultés et profils IA avec preuve d’écarts cohérents sur les huit mondes | Partiel | Partiel | [Mesurer dispersion, contacts et abandons par graine](../godot/scripts/race/racer_state.gd) |
| A06 | Chrono avec fantôme local compatible, temps de secteur et reprise après version incompatible | Ouvert | Ouvert | Prototype du tour de K-17 au §9 |

### B. Saison et carrière

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| B01 | Dix Coupes dédiées de quatre manches et un Grand Open de huit | Acquis | Acquis | [Calendriers et finale](../godot/scripts/data/game_database.gd) |
| B02 | Qualification après une Coupe, reprise du plateau et classement cumulé | Acquis | Acquis | [Conditions d’accès et continuité](../godot/tests/narrative_progression_test.gd) |
| B03 | Introduction, huit entrées de Codex et trois issues selon le champion | Acquis | Acquis | [Voir aussi le Codex et le bilan de saison](../godot/scripts/data/race_broadcast.gd) |
| B04 | Chrono solo sans victoire, podium ou multiplicateur de difficulté IA | Partiel | Acquis | [Contrôles des compteurs, du gain et du record](../godot/tests/career_integrity_test.gd) |
| B05 | Départage sportif annoncé avant le départ et bilan détaillé | Partiel | Partiel | [Remplacer le dernier tri par identifiant](../godot/scripts/systems/game_session.gd) |
| B06 | Contrats de rivalité persistants et récompenses de maîtrise par catégorie | Ouvert | Ouvert | Premiers contrats du carnet au §9 |

### C. Châssis et préparation

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| C01 | Dix cadres avec dix profils de conduite distincts | Acquis | Acquis | [Réponse des commandes et paramètres](../godot/tests/race_category_test.gd) |
| C02 | Cinquante configurations modulaires par cadre avec géométrie et statistiques | Acquis | Acquis | [Dix technologies et cinq montages](../godot/tests/locomotion_catalog_test.gd) |
| C03 | Dix-huit modules en trois emplacements et quatre familles d’améliorations | Acquis | Acquis | [Données et compatibilités](../godot/scripts/data/game_database.gd) |
| C04 | Montage de repli autorisé pour les 500 combinaisons dans les trois classes | Partiel | Acquis | [Exception du montage constructeur du Pod](../godot/tests/career_integrity_test.gd) |
| C05 | Coût, comparaison et prévisualisation 3D avant achat | Acquis | Acquis | [Brouillon distinct du montage sauvegardé](../godot/scripts/ui/garage.gd) |
| C06 | Choix du règlement avec détail de chaque pièce conservée ou remplacée avant le départ | Partiel | Partiel | [Homologation en course, détail préalable à compléter](../godot/scripts/race/race_controller.gd) |

### D. Circuits et physique

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| D01 | Huit tracés avec adhérence, identité visuelle et deux risques par monde | Acquis | Acquis | [Profils de décors et catalogue](../godot/tests/track_scenery_production_test.gd) |
| D02 | Longueurs indiquées sur les huit fiches conformes à l’axe réellement parcouru | Partiel | Acquis | [Mesure de la courbe au mètre](../godot/tests/career_integrity_test.gd) |
| D03 | Largeur minimale de 35 m et départ en quatre rangées de deux | Acquis | Acquis | [Contrat de gabarit et de dégagement](../godot/scripts/world/track_safety.gd) |
| D04 | Volumes de collision, zones de danger par voie et anticipation par l’IA | Acquis | Acquis | [Contrôles des volumes et des dangers](../godot/tests/physics_hazard_test.gd) |
| D05 | Dépassements vérifiés pour tous les grands montages dans les virages et les deux vues | Partiel | Partiel | [Ajouter des essais dynamiques sur les huit circuits](../godot/tests/physics_hazard_test.gd) |
| D06 | Itinéraire alternatif homologué avec jonction, IA et décompte des tours | Ouvert | Ouvert | Prototyper La Cale renversée au §9 |

### E. Menus et hangar

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| E01 | Accueil autonome et navigation séparée mode, catégorie, circuit puis départ | Partiel | Acquis | [Parcours dédié et étapes conditionnelles](../godot/scripts/ui/main_menu.gd) |
| E02 | Reprise de la Coupe depuis l’accueil et confirmation avant de la remplacer | Partiel | Acquis | [Écrans de reprise et de confirmation](../godot/scripts/ui/main_menu.gd) |
| E03 | Pages carrière, son, accessibilité et guide des commandes | Partiel | Acquis | [Navigation par sections](../godot/scripts/ui/main_menu.gd) |
| E04 | Hangar plein écran, tiroirs refermables et second niveau de détail | Partiel | Acquis | [Ouverture, retour et aperçu](../godot/tests/garage_preview_test.gd) |
| E05 | Confirmation avant dépense et protection du brouillon à la sortie | Partiel | Acquis | [Validation ou annulation](../godot/scripts/ui/garage.gd) |
| E06 | Parcours de première prise en main validé par cinq joueurs sur profil vierge | Ouvert | Ouvert | Observer les hésitations et les erreurs du §3 |

### F. Image et animation

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| F01 | Profils de coque détaillés, compresseurs et matériaux distincts des vérins, optiques et surfaces chaudes | Partiel | Acquis | [Contrôler aussi les matériaux au §8](../godot/scripts/visual/aero_mesh.gd) |
| F02 | Animations des architectures et activité des quatre mécanos du hangar | Acquis | Acquis | [Mouvements des cadres et équipe au garage](../godot/tests/mecha_animation_test.gd) |
| F03 | Sept habitacles, trois sensoriums et transition TPS/FPS liée au départ | Acquis | Acquis | [Contrats des dix vues internes](../godot/tests/fps_presentation_test.gd) |
| F04 | Illustration d’accueil et visuels dédiés aux dix catégories et huit tracés | Ouvert | Acquis | [Identifiants et découpes des planches](../godot/scripts/ui/league_art.gd) |
| F05 | Neuf portraits et huit pictogrammes d’objet raccordés au Codex et au HUD selon leur usage | Ouvert | Acquis | [Portraits dans le Codex et objets aussi en course](../godot/scripts/ui/codex_screen.gd) |
| F06 | Origine, dimensions, empreintes et usages des PNG documentés | Acquis | Acquis | [Contrôle automatique des fichiers](../godot/assets/textures/openai/manifest.json) |

### G. Profil et économie

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| G01 | Migration des anciennes Coupes et profils vers le format courant | Acquis | Acquis | [Profil v6 et schéma de Coupe v4](../godot/scripts/systems/save_system.gd) |
| G02 | Écriture temporaire, secours et isolement d’un fichier illisible | Acquis | Acquis | [Ordre de récupération local](../godot/scripts/systems/save_system.gd) |
| G03 | Retour au solde et au profil précédents avant le signal d’échec d’écriture | Partiel | Acquis | [Neuf échecs simulés puis reprise avec débit unique](../godot/tests/career_integrity_test.gd) |
| G04 | Reprise de manche et de réglages vérifiée après fermeture sur le Web public et mobile | Partiel | Partiel | [Conserver les relevés des deux navigateurs et profils réels](../godot/tests/runtime_flow_test.gd) |
| G05 | Records séparés par piste, mode, classe, aides et version de physique | Partiel | Partiel | [Seuls piste et mode sont discriminés actuellement](../godot/scripts/systems/save_system.gd) |
| G06 | Références chrono, prix et gains par minute calibrés sur des courses mesurées | Partiel | Partiel | [Comparer les temps du §7 et la fréquence du bonus](../godot/scripts/systems/game_session.gd) |

### H. Accessibilité, mobile et son

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| H01 | Clavier, manette et commandes tactiles intégrés en course | Acquis | Acquis | [Entrées et actions de course](../godot/scripts/input/mobile_touch_controls.gd) |
| H02 | Contraste renforcé, grands textes et réduction des animations disponibles | Acquis | Acquis | [Réglages disponibles et thème](../godot/scripts/ui/ui_theme.gd) |
| H03 | Réaffectation persistante des commandes et détection des conflits | Ouvert | Ouvert | Prévoir aussi remise à zéro et annulation |
| H04 | Parcours intégral grands textes, contraste et mouvement réduit sur appareils physiques | Partiel | Partiel | [Combiner les trois aides et relever les débordements](../godot/scripts/ui/main_menu.gd) |
| H05 | Moteur sonore, événements et activation audio Web après interaction | Acquis | Acquis | [Synthèse et lecture locale](../godot/scripts/audio/audio_director.gd) |
| H06 | Signature sonore de chaque monde et mixage validé au casque et sur téléphone | Partiel | Partiel | [Ajouter les ambiances et mesurer l’intelligibilité](../godot/scripts/audio/audio_director.gd) |

### I. Validation et diffusion

| ID | Critère | 2.7 | 2.8 | Preuve et portée |
|---|---|---|---|---|
| I01 | Suites de régression Godot référencées dans l’intégration continue | Acquis | Acquis | [Contrôle de la liste des scripts, exécution séparée](../.github/workflows/quality.yml) |
| I02 | Export Web contrôlé et procédure de vérification du contenu versionné | Acquis | Acquis | [Présence du processus, qualification à répéter par version](../docs/QA_REPORT.md) |
| I03 | Parcours réel complet après déploiement, reprise hors ligne et retour de version testés | Partiel | Partiel | [Conserver URL, version, captures et incident de reprise simulé](../docs/QA_REPORT.md) |
| I04 | Temps d’image et mémoire mesurés sur PC, Android et iOS après trois manches | Ouvert | Ouvert | Relevés du §10 sur appareils nommés |
| I05 | Langues de sortie testées, crédits, licences et dossier boutique revus ensemble | Partiel | Partiel | [Provenance des images disponible, dossier global à établir](../godot/assets/textures/openai/manifest.json) |
| I06 | Enquête de satisfaction, incidents bloquants classés et décision de sortie tracée sur la version finale | Ouvert | Ouvert | Établir le bilan de sortie par plateforme |
