# Reprise de MECHA OVERDRIVE 2.14.0 · Fronts stellaires

## État vérifié

[Revue illustrée](docs/audits/2.14.0.md) · [100 grilles](docs/audits/2.14.0-grilles.md) · [QA](docs/QA_REPORT.md) · [Bible](docs/BIBLE_DU_JEU.md) · [Suivi](docs/progression.html). 40 critères acquis, 10 partiels et 4 ouverts. Comparer [le manifeste public](https://mecha-overdrive.vercel.app/godot3d/build.json) à [l’export local](godot3d/build.json) avant tout essai en ligne. L’empreinte de cette version commence par `8068c8e8`. Une limitation Vercel a déjà retardé une publication.

Les 32 suites du [workflow](.github/workflows/quality.yml) et les contrôles Web ont réussi localement. Les captures sont dans [le dossier d’audit](docs/audits/assets/2.14.0-after). Les scripts suivants sont relatifs à [godot/scripts](godot/scripts).

| Fonction | Fichiers à ouvrir | Contrat à préserver |
|---|---|---|
| Météo | `visual/weather_front.gd`, `cloud_volume.gdshader`, `race_atmosphere.gd`, `circuit_surface.gdshader`, `visor_rain.gdshader`, `race/race_controller.gd`, `audio/audio_director.gd` | L’horloge à pas fixe gouverne l’adhérence. Préserver les anciens chronos de compétition et les contrats sans variation de grip. `+front1` et `+drive1` distinguent les nouvelles règles. |
| Relief et ville | `visual/scenery_fabrication.gd`, `visual/scenery_finish.gdshader`, `assets/textures/openai/manifest.json` sous godot | Ne pas inclure les quadrants voisins dans les niveaux de détail de Strata. Le champ 48³ est livré dans le dépôt. Sa régénération exige un moteur graphique actif avec `res://tests/bake_cloud_density.gd`. |
| Qualité | `visual/render_quality.gd`, `app.gd`, `ui/main_menu.gd`, `systems/save_system.gd` | Les trois résolutions concernent la scène. Les cibles tactiles et le texte conservent leurs dimensions. |
| Carrière | `systems/league_season.gd`, `systems/game_session.gd`, `ui/season_cinematic.gd`, `ui/results_screen.gd` | Profil v6, choix de saison 03 persistant, classement provisoire en cas de refus d’écriture, primes uniques et dix maîtrises. |
| Chocs et trajectoires | `mecha/breakaway_panel.gd`, `impact_rig.gd`, `exhaust_stream.gd`, `racer_visual.gd`, `race/racer_state.gd` | Carénage libéré à 60 % d’usure. Débris visuels sans collision entre concurrents. Le poursuivant relâche sous 25 cm de marge latérale lors du chevauchement. |

## Prochaine action

1. Démarrer `node tools/server.mjs 8134` puis lancer `py tools/measure-grid.py --trace --out .tmp/next-grid` dans un second terminal avec Chrome et Playwright Python. Répéter à froid cinq fois, contrôler la médiane et le pire intervalle. Le dernier relevé donne 5,697 s à froid et 0,763 s à la relance. La coupure maximale de 1,789 s reste supérieure à la 2.13.
2. Sur un Android et un iPhone en paysage, ouvrir Jouer → Course rapide → Pod vectoriel → Couronne Tempête. Comparer Auto et Éco dix minutes, suivre cadence, température, gestes simultanés et visibilité des virages. En cockpit, contrôler la pluie et ses exclusions. Vérifier le son sur matériel.
3. Relancer les [scénarios de grilles](docs/audits/2.14.0-grilles.md) après toute modification de l’IA. Priorité aux 98 contacts de l’Octopode en orbite et aux 124 impacts sur les dix grilles de trois tours avec objets. Étendre au Grand Open et aux montages extrêmes.
4. Après modification des sources du jeu, suivre [la procédure Godot](godot/README.md), puis lancer `node tools/progress.mjs --write`, `npm run qa`, `npm run progress` et les suites Godot dans un profil de test. Vérifier le manifeste et les neuf fichiers de l’export servi.
