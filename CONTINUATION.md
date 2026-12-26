# Reprise de MECHA OVERDRIVE 2.13.0

## État de la branche Godot 3D

Les quatre chantiers de la 2.12.0 sont intégrés. [Revue et captures](docs/audits/2.13.0.md) · [Validation](docs/QA_REPORT.md) · [Bible](docs/BIBLE_DU_JEU.md) · [Suivi](docs/progression.html). Le tableau compte 39 acquis, 11 partiels et 4 ouverts. Le [manifeste](godot3d/build.json) identifie l’export par `bbde984b`. Avant tout test public, comparer avec [la version servie](https://mecha-overdrive.vercel.app/godot3d/build.json). Une limitation de déploiement a déjà retardé une mise en ligne.

| Travail intégré | Sources principales | Vérification à conserver |
|---|---|---|
| Départ Web et mobile, ombres de contact ou dynamiques | `app.gd`, `race/race_controller.gd`, `world/track_factory.gd`, `visual/circuit_surface.gdshader`, `visual/material_library.gd` | `staged_start_test.gd`, 16 étapes en grille complète, 9 en solo. Pendant le chargement, compteur bloqué et commandes coupées. |
| Dépassement et entrée aux ateliers | `race/racer_state.gd`, `race/race_collision_system.gd` | [Protocole des 80 grilles](docs/audits/2.13.0-grilles.md). 1 456 impacts et 640 arrivées en un tour. |
| Contrats et teinte Givre | `race/k17_contract.gd`, `systems/game_session.gd`, `systems/save_system.gd`, `ui/main_menu.gd`, `ui/race_hud.gd`, `ui/results_screen.gd`, `ui/garage.gd` | `k17_contract_test.gd`. Conserver l’ordre thaw, relay, beacon, la prime unique de 2 700 CR au total et le réessai si l’écriture échoue. |
| Réparation indépendante en 0,96 s | `mecha/impact_rig.gd`, `mecha/impact_skin.gdshader`, `mecha/pod_dynamics.gd`, `ui/garage_bench.gd` | `impact_rig_test.gd` et `impact_rig_capture.gd`. Vérifier les deux flancs et le mode mouvements réduits. Garder les records avec avaries séparés par `+drive1`. |

Les sources sont dans [godot/scripts](godot/scripts) et les contrôles dans [godot/tests](godot/tests). La série est accessible dans Jouer → Contrats de K-17. La troisième prime débloque la peinture Givre. Le banc d’essai du hangar laisse la carrière intacte.

## Prochaine action

1. Démarrer `node tools/server.mjs 8134` depuis la racine. Dans un second terminal avec Chrome et Playwright Python, lancer `py tools/measure-grid.py --trace --out .tmp/grid-01`. Contrôler les images de configuration et de pause. Répéter avec des dossiers distincts. Rechercher la pointe de 1,668 s observée après la grille, en isolant les premières apparitions de matériaux d’impact et d’effets de course avant toute modification. La préparation à froid prend encore 5,58 à 6,05 s sur Chrome logiciel.
2. Sur un Android et un iPhone en paysage, comparer les deux réglages d’ombres, le son et les appuis simultanés. Aller jusqu’au bilan du deuxième et du troisième contrat Web puis vérifier Givre après fermeture. Les trois parcours sont testés sous Godot, le premier est aussi validé sur Web avec rechargement.
3. Étendre [les grilles](docs/audits/2.13.0-grilles.md) aux montages extrêmes et à la catégorie mixte. Examiner en priorité les 80 impacts de la grille Hexapode sur l’Arc Polaire et la perte moyenne de 0,728 s du Rouleur.
4. Avant toute livraison, exécuter `npm run qa`, `npm run progress` et les suites du [workflow](.github/workflows/quality.yml) sur un profil isolé. Si les sources exportées changent, suivre [la procédure Godot](godot/README.md) et contrôler les neuf fichiers publiés.
