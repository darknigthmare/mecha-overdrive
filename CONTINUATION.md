# Reprise de MECHA OVERDRIVE 2.18.0 · Terres libres

[Bible](docs/BIBLE_DU_JEU.md) · [Tableau](docs/progression.html) · [Audit](docs/audits/2.18.0.md) · [Tests](docs/QA_REPORT.md) · [Export](godot3d/build.json)

L’édition principale est dans `godot`. Le jeu Canvas historique reste indépendant. La 2.18.0 porte l’empreinte `52cde9ccf8eafebec97de58eb20b1909080d7e1c3f68e402e59519332c0bb281`. Le jeu dispose de quatre régions en terrain libre en plus des huit circuits de la Ligue. La grille de la bible atteint 46 critères acquis sur 54, avec six partiels et deux ouverts.

## Contrôle à la reprise

1. Vérifier `git status -sb`, `git log -1`, l’état du déploiement du même commit et le [manifeste public](https://mecha-overdrive.vercel.app/godot3d/build.json). Si l’empreinte diffère, identifier la version réellement servie. Contrôler aussi les octets du PCK, l’écran de chargement, le gestionnaire 3D et le cache du portail. Relever toute limite d’hébergement avant une nouvelle tentative.
2. Ouvrir la [version 3D](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive) dans un nouveau profil. Terres libres → 5 raids → La Première Traversée → Pod vectoriel. Passer en cockpit, suspendre depuis la pause et recharger. Terres libres → Suite du raid doit proposer Kharis et garder la vue cockpit après retour sur la grille. Terminer l’étape, vérifier les points, le tableau et le départ de Nacre. Refaire en parallèle d’une Coupe. Le profil de production doit rester distinct des essais automatisés.
3. Depuis Hors ligne, installer la copie, recharger sans réseau et choisir Nacre → Exploration. Vérifier la carte et la photo puis la récupération en ligne. Sur HTTPS, contrôler les deux périmètres séparés `/` et `/godot3d/`. Les fichiers applicatifs restent dans Cache Storage et le profil dans les données de Godot. Ne jamais vider l’ensemble des données du site pour tester le retrait.
4. Reprendre ensuite sur Android et iOS physiques, enchaîner trois manches avec la météo et relever médiane, 95e centile, mémoire et surchauffe. Refaire en Éco et sous grands caractères. Recueillir le parcours spontané de cinq joueurs sur des profils vierges.

## Contrats de développement

- Le fichier `godot/scripts/data/frontier_atlas.gd` relie géométrie, signalétique, titres et sauvegarde. Garder les identifiants, les ordres des relais et les index de sauts. La sortie d’un raid ne doit pas consommer la Coupe de carrière. L’ancien enregistrement de circuit utilise une largeur propre à sa génération.
- En cas de changement du relief, vérifier d’abord les éléments de `world/frontier_course.gd` et les coordonnées de `world/frontier_gallery.gd`. Tester un passage au sol, sur la voie haute et les entrées aux deux extrémités, puis les portées. Le relief de pilotage et le rendu doivent rester cohérents. La carte ne doit jamais téléporter le pilote.
- Les primes sont dans `systems/race_purse.gd`. Comparer les tables avec les relevés bruts. La commande `node tools/progress.mjs` contrôle les correspondances et les empreintes des images. Ne pas réinterpréter un changement d’objectif comme une ancienne meilleure performance.
- Les scripts d’essai, leurs options et l’ordre d’import sont dans `.github/workflows/quality.yml`. Depuis la racine, `godot --headless --path godot --script res://tests/frontier_tour_test.gd -- --raid pioneers tracked` conduit la série complète. Pour les mesures de rendu, lancer ce script sans `--headless` avec `--resolution 1440x810 --disable-vsync` et `-- --bench`. Pour les 208 grilles, lancer `frontier_pack_test.gd` sans `--quick`. Pour les dépassements utiliser `passing_clearance_test.gd -- --full`.
- Exporter les versions Windows et Web selon [les instructions Godot](godot/README.md). Signer les empreintes Web avec `npm run stamp:godot-web` puis vérifier `npm run qa` et `npm run progress`. Le dossier d’export n’est pas le modèle HTML source, qui se trouve dans `godot/web`.

## Évolution de gameplay à essayer

Faire dépendre une traversée de Nacre de la marée avec une branche sèche permanente. Prototyper le passage dans une session d’essai, comparer les dix types de locomotion et vérifier que l’IA, la carte, le retour arrière dans Nexus TV et le guidage du courrier utilisent la même horloge. Ne pas modifier les anciennes courses archivées sans versionner la géométrie.
