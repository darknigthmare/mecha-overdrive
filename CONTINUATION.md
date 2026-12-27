# Reprise de MECHA OVERDRIVE 2.24.0 · Rivages

[Guide de pilotage](docs/guide-circuit-zero.html) · [Atlas](docs/atlas-rivages.html) · [Bible](docs/BIBLE_DU_JEU.md) · [46 acquis sur 54](docs/progression.html) · [Revue en 18 points](docs/audits/2.24.0.md) · [Export](godot3d/build.json)

## Point de départ

Partir du dernier `main` contenant Rivages. Les développements 2.18 des Terres libres et 2.22 du Grand Tour ont été réunis en 2.23. Les archives de ces numéros restent indépendantes. La 2.24 ajoute Orée, Ione, six Deltas, les marées, les portes, la faune, les convois et l’atelier. Le portage du jeu léger se trouve dans `js`, le jeu principal dans `godot`. Les essais locaux sont détaillés dans le [rapport QA](docs/QA_REPORT.md). Le manifeste hébergé identifie ce que reçoit effectivement un navigateur.

1. Lire `git status -sb`, `git log -3 --oneline` puis `godot3d/build.json`. Vérifier que le numéro et l’empreinte des sources correspondent à la version étudiée.
2. Importer avec Godot 4.7.2. Utiliser un profil de test séparé de toute carrière personnelle pour les suites qui écrivent dans `user://`. Depuis la racine, exécuter `godot --headless --editor --path godot --quit`, `npm run qa` puis `npm run progress`. La [CI](.github/workflows/quality.yml) indique les 98 commandes Godot et leurs paramètres.
3. Démarrer avec `npm start` et suivre l’adresse affichée. Dans l’atlas, ouvrir `#atlas=race.or_delta.OBO`. Tester la seconde branche bleue et vérifier qu’une autre sortie reste possible. Revenir en exploration puis viser un portail. Tester séparément `#atlas=OR-IMQWVU` avec six repères. La longueur attendue est de 2,13 km. Le code se charge en brouillon.
4. Essayer aussi le hangar à pied, la carte du vaisseau et le retour depuis une zone. Suspendre une Coupe, un raid et un week-end avant de fermer l’application. Revenir à la grille de chacun et contrôler les points, le châssis et les sept adversaires.

## Contrats de développement

- Les scripts d’origine et les changements par domaine sont [référencés dans l’audit](docs/audits/2.24.0.md#16-points-dentrée-techniques). Conserver les identifiants de courses, les ordres des relais, les numéros des passages et la migration du profil v6. Un raid reprend au départ de la manche. La position d’exploration n’est pas une sauvegarde permanente.
- Les limites physiques et le relief résident dans `world/frontier_course.gd`. Les routes publiques viennent de `data/frontier_atlas.gd`, les spéciales de `world/frontier_roadbook.gd`. Une modification de terrain doit conserver les anciennes bandes de Nexus TV ou choisir un nouvel identifiant de géométrie. Les deux gués de Nacre utilisent le temps de course. Les anciens enregistrements conservent leur état sans marée.
- Après une modification de la carte, reconstruire l’atlas via `godot --headless --path godot --script res://tests/frontier_catalogue_test.gd -- --write`. Vérifier les fichiers de `media/rivages` et les liens en lançant `npm run test:atlas` et, avec Playwright, `npm run test:atlas-browser`. Tester aussi le portrait, la rotation de l’écran, le clavier et l’annulation de contact.
- Les essais longs sont complémentaires de la CI. Lancer `godot --headless --path godot --script res://tests/frontier_delta_test.gd -- --all` puis `frontier_pack_test.gd` sans option et avec `-- --cards`. Pour les dépassements, lancer `passing_clearance_test.gd -- --full --layouts`. Les grilles peuvent être divisées en cinq lots via `-- --shard=0/5` à `4/5`. `frontier_tour_test.gd -- --raid twins tracked` joue les quatre étapes du premier raid Delta. Pour mesurer les images, lancer ce dernier script sans `--headless` avec `--resolution 1440x810 --disable-vsync` et `-- --bench`. Garder les prises de vue dans une session séparée.
- Les barèmes de `systems/race_purse.gd` sont rapprochés des CSV de `docs/audits/2.24.0-*.csv`. Avant de changer les vitesses ou le contact au sol, conserver les résultats actuels comme témoin. Rejouer les dix catégories et séparer les relevés des joueurs de ceux obtenus par script.
- Exporter Web et Windows depuis les [instructions Godot](godot/README.md). Modifier la source du lanceur dans `godot/web`. Après export, appliquer `npm run stamp:godot-web` puis `npm run qa` et `npm run progress`. Le PCK Web physique est la première des 18 parties. Le manifeste désigne à la fois le fichier reconstitué et ses parties. `node tools/portable.mjs` produit le fichier autonome sous un nom encore libre.

## Validation et prochaine action

La première action de recette consiste à partir d’un profil vierge sur un appareil physique et à tester le premier départ, un raid suspendu puis une reprise après fermeture complète. Documenter les restrictions signalées par le système, le matériel, le son et les durées d’image sur trois manches. La [fiche de diffusion](docs/RIVAGES_SORTIE.md) détaille les points ouverts. Les essais PC et les interactions tactiles simulées ont déjà été effectués.

Pour le prochain travail de pilotage, prendre le [prototype K-17](docs/BIBLE_DU_JEU.md#9-extensions-proposées-pour-la-prochaine-saison). Commencer sur le tracé principal de l’Arc Polaire en Bipède lourd de série avec une démonstration isolée des records du profil. Vérifier la compatibilité des temps intermédiaires, le comportement en cas de changement de physique et la conservation des seize places de fantômes.
