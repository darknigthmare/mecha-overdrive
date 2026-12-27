# Reprise de MECHA OVERDRIVE 2.23.0 · Grand Tour et Terres libres

[Circuits évolutifs](docs/PISTES_222.md) · [Villes](docs/VILLES_222.md) · [Épaves](docs/CASSE_222.md) · [Arrêts aux stands](docs/STANDS_222.md) · [Vaisseau](docs/VAISSEAU_222.md) · [Championnat](docs/GRAND_TOUR_222.md)

Les versions 2.18.0 à 2.22.0 de la branche du Grand Tour rejoignent les Terres libres de la branche principale. Les trois parcours de carrière conservent leurs données dans le profil v6. Les circuits de la Ligue ont quatre variantes. Les pistes de terrain gardent leur règlement et leur carte. Les enregistrements restent distingués par version de parcours. Le chargeur hors ligne vérifie aussi chaque morceau du paquet du jeu.

## Terres libres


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


## Grand Tour


[Circuits évolutifs](docs/PISTES_222.md) · [Villes](docs/VILLES_222.md) · [Épaves](docs/CASSE_222.md) · [Arrêts aux stands](docs/STANDS_222.md) · [Vaisseau](docs/VAISSEAU_222.md) · [Championnat](docs/GRAND_TOUR_222.md)

Le Grand Tour conserve son état dans le profil. Les essais et qualifications sont séparés du classement dans app.gd. Le paiement et les points sont sauvegardés ensemble. Les tests de transition sont dans weekend_test.gd. Le rendu sur appareils physiques reste à vérifier. [Rapport des essais](docs/QA_REPORT.md).

## Reprise historique de MECHA OVERDRIVE 2.18.0 · Les Convois libres

[Guide de la tournée](docs/CONVOIS_LIBRES.md) · [Étude et propositions](docs/INSPIRATIONS_COURSE.md) · [Qualification](docs/QA_REPORT.md)

Commencer par les trois suites convoy de la procédure Quality avec Godot 4.7.2. Conserver les identifiants de mission et la déduction des primes déjà versées. Le Pod a validé toutes les étapes en simulation. Vérifier la finale avec les cadres lourds, jouer à la manette physique et contrôler la reprise dans Safari iOS. Le nouveau profil est compatible avec la version 6. Une ancienne édition peut ignorer les données de tournée à la réécriture.

## Reprise historique de MECHA OVERDRIVE 2.17.0 · Écuries en piste

[Revue et priorités](docs/audits/2.17.0.md) · [Essais](docs/QA_REPORT.md) · [Progression](docs/progression.html) · [Bible](docs/BIBLE_DU_JEU.md) · [Manifeste](godot3d/build.json)

L’édition principale est dans godot. Le jeu Canvas historique reste indépendant. La source de l’export 3D correspond à 46d8722a79c6ea2e803fbd20a2b32d2ca940a2bf2de178ae83a16a58549c41b4. Contrôler le manifeste public et le statut Vercel du commit avant d’annoncer la diffusion.

## Reprendre l’atelier

1. Dans Hangar → Atelier → Livrée, ouvrir Finition puis Marques et activer le numéro. Le zéro interne masque le numéro, les indices 1 à 100 correspondent à 00 à 99. Ajouter les nouveaux styles à la fin de Workshop.CHOICES pour préserver profils, rivaux et archives.
2. Dans Mes plans, vérifier les six emplacements de chaque châssis et le montant avant achat. Le brouillon A reste en mémoire pendant la visualisation de B. Le champ plans est optionnel sur les anciens profils v6. Préserver la restauration du profil en cas d’échec et la validation des teintes de K-17.
3. En vue Équipe, le pilote quitte le poste. Vérifier le retour au siège après changement de tenue ou de peinture. Les intérieurs sont à 24 maillages et 3 456 triangles, optimiser avant d’ajouter des détails.
4. Pour les deux voies, relire foundry_junction.gd, world_routes_test.gd et replay_archive.gd. Conserver les tracés de K-17, les archives anciennes et la séparation des références de chrono. L’Arc Polaire mérite plusieurs essais d’endurance avec repérage des contacts par secteur.

## Vérification

Importer le projet avec Godot 4.7.2 et exécuter les 44 suites de .github/workflows/quality.yml. Les tests pilot_presence et garage_plans acceptent -- --capture sous GPU. Pour les grilles, le script category_pack_test.gd accepte -- --shard=0/5 puis les quatre autres lots. Après modification des sources du jeu, exporter le preset Web dans godot3d/mecha-overdrive.html puis lancer npm run stamp:godot-web, node tools/progress.mjs --write, npm run progress et npm run qa. Le fichier .import de l’atlas livery_ink.svg doit rester versionné pour la génération des mipmaps.
