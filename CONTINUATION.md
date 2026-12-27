# Reprise de MECHA OVERDRIVE 2.15.0 · Nexus TV

[Rapport illustré](docs/audits/2.15.0.md) · [Qualification](docs/QA_REPORT.md) · [Progression](docs/progression.html) · [Bible](docs/BIBLE_DU_JEU.md) · [Manifeste](godot3d/build.json)

Les quatre axes de cette version sont intégrés dans la branche Godot. Profil v6 compatible avec les parties existantes. Les 36 suites locales ont réussi. La grille de sortie reste à 40 acquis, 10 partiels et 4 ouverts. Vérifier la révision publique en comparant [son manifeste](https://mecha-overdrive.vercel.app/godot3d/build.json) à l’empreinte b2864e0e72d42ce1cf0cdabadd969be96c22465e9f0ea4bb39f4a47f21f9156a.

## Prochaine action

1. Rejouer cinq fois la mesure de la grille sur un PC au repos. Lancer node tools/server.mjs 8134 puis py tools/measure-grid.py --trace --out .tmp/grid-next dans un autre terminal. Comparer les journaux GRIDLOAD et les pauses de compilation. Pour caractériser un téléphone, jouer ensuite dix minutes sur Android et iOS, observer mémoire et température, activer Voix TV avec une synthèse française et vérifier la restitution sonore.
2. Sur un profil isolé, mettre Soleil sur Nuit et Qualité sur Auto. Choisir Course rapide, Pod vectoriel et Couronne Tempête. Finir trois tours, ouvrir Rediffusion, déplacer le curseur, changer les quatre angles. Vérifier le classement au retour, puis relancer une course. Contrôler que la scène conservée pour la rediffusion est libérée en quittant le résultat.
3. Reprendre les contacts de l’Octopode en orbite et les dix grilles d’endurance avec objets. Les [mesures de la 2.14](docs/audits/2.14.0-grilles.md) donnent les références et les commandes. Étendre ensuite aux variantes extrêmes et au Grand Open.

## Points de modification

- Les [fichiers du rendu](docs/audits/2.15.0.md#16-fichiers-principaux) reprennent l’horloge de simulation dans RaceController._present_world. Conserver les protections de K-17 et des chronos. La pluie utilise des volumes colorés pour les reflets proches. Les rayons sont limités au ciel.
- Les mouvements des nouvelles populations et les projections ne doivent jamais influencer une collision. Garder les tests des budgets et des trois variantes des arbres et récifs.
- Conserver les seuils de rupture par flanc de 60 et 84 %. Tester les interactions entre réparation, cockpit, arrêt, Éco et réduction des mouvements.
- FinishTape et ReplayConsole n’écrivent jamais de classement. Faire passer broadcast_test.gd pour toute évolution de la scène de résultats. L’activation de la voix est facultative.
- Réexporter après modification des sources Godot, puis npm run stamp:godot-web, npm run qa et npm run progress. Refaire les [36 commandes de contrôle](.github/workflows/quality.yml) avec une sauvegarde isolée. Lors d’une évolution du tableau, générer docs/progression.html avec node tools/progress.mjs --write.
