# Reprise de MECHA OVERDRIVE 2.21.0 · Du quai à la piste

[Quartiers](docs/QUARTIERS_221.md) · [32 tracés](docs/TRACES_221.md) · [Écurie](docs/ECURIE_221.md) · [Essais, rivalités et débrief](docs/PADDOCK_221.md)

La version 2.21.0 intègre les six évolutions dans le projet Godot. Les parcours libres utilisent paddock_run.gd. Leurs essais sont séparés des résultats officiels dans app.gd. Les tests de transition sont dans paddock_activity_test.gd. Le rendu sur appareils physiques reste à vérifier. [Rapport des essais](docs/QA_REPORT.md).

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
