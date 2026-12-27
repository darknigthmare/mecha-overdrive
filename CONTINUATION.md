# Reprise de MECHA OVERDRIVE 2.16.0 · Signatures de piste

[Revue et fichiers modifiés](docs/audits/2.16.0.md) · [Essais](docs/QA_REPORT.md) · [Progression](docs/progression.html) · [Bible](docs/BIBLE_DU_JEU.md) · [Manifeste](godot3d/build.json)

L’édition principale est dans godot. Le profil v6 reçoit les styles par châssis. Nexus TV stocke la dernière épreuve séparément dans user://nexus-tv.mor. La grille atteint 41 critères acquis, 10 partiels et 3 ouverts. Les 40 suites locales passent. Le serveur local distribue le jeu 3D à /godot3d/mecha-overdrive.html. L’index à la racine conserve l’édition Canvas.

## Première vérification

Comparer https://mecha-overdrive.vercel.app/godot3d/build.json à 9240b82e31e3efe14354ac39170c1d4393e94174a394ac5491fcace8b499a361. Si la production sert encore une autre source, vérifier le statut Vercel de main et la disponibilité du quota. Déployer la révision déjà testée à la réouverture du quota. Vérifier la révision du manifeste, les neuf fichiers de jeu et le retour d’une sauvegarde après rechargement.

## Prochain chantier

1. Refaire cinq fois sur PC au repos le parcours de chargement, puis trois courses sur Android et iOS. Depuis la racine, lancer node tools/server.mjs 8134 puis py tools/measure-grid.py --trace --out .tmp/grid-next. Relever les temps d’image, la mémoire et le confort audio. Examiner scripts/visual/grid_warmup.gd et scripts/visual/render_quality.gd sous godot.
2. Sur un profil isolé, choisir le Pod dans Hangar, changer les onze réglages dans Atelier, enregistrer et recharger. Jouer trois tours sur Fonderie Néon. Prendre le viaduc, le tunnel puis le viaduc avec boost. Contrôler le classement et les tenues au podium. Recharger, ouvrir Nexus TV, chercher les deux jonctions, cadrer puis enregistrer une photo.
3. Étendre l’essai sur les [dix grilles de référence](docs/audits/2.16.0-grilles.csv) à trois tours et trois graines. Mesurer les contacts et les trajectoires des plus grands cadres dans les deux vues avant une seconde bifurcation. Les fonctions de choix et de distance sont dans godot/scripts/world/foundry_junction.gd.
4. Ajouter des préréglages nommés dans le profil par châssis, avec comparaison, coût des pièces manquantes et vérification de restauration en cas d’échec. Conserver les indices du catalogue dans godot/scripts/data/workshop_style.gd. Tester le passage depuis les profils v6 sans champ styles.
5. Pour étendre les archives, partir de godot/scripts/race/replay_archive.gd. Prévoir un espace borné et la suppression explicite des courses. Conserver le rejet des fichiers corrompus et les résultats indépendants de la relecture.

## Vérification après modification

Avec Godot 4.7.2, importer le projet puis exécuter les suites de .github/workflows/quality.yml. Les tests workshop_style_test.gd et director_test.gd acceptent -- --capture sous GPU. works_test.gd accepte -- --all-mounts. Après toute modification du jeu, exporter le preset Web dans godot3d/mecha-overdrive.html, exécuter npm run stamp:godot-web, node tools/progress.mjs --write, npm run progress et npm run qa. Le fichier build.json doit correspondre aux véritables fichiers exportés.
