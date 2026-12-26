# Reprendre MECHA OVERDRIVE · Circuit Zero

## État de la branche Godot 3D

La version 2.12.0 simule les avaries latérales des dix châssis. La course rapide et l’élimination les activent par défaut. Les Coupes et le contre-la-montre gardent leurs références. Conserver la séparation des records avec le suffixe `+drive1`. Le banc du hangar utilise la même simulation sans modifier la carrière.

- [Bible du jeu](docs/BIBLE_DU_JEU.md) et [suivi des 54 objectifs](docs/PROGRESSION.md). 39 acquis, 9 partiels, 6 ouverts.
- [Revue illustrée](docs/audits/2.12.0.md) et [rapport de qualification](docs/QA_REPORT.md).
- [Simulation](godot/scripts/race/drive_condition.gd), [pilotage](godot/scripts/race/racer_state.gd), [course et stratégies](godot/scripts/race/race_controller.gd), [banc](godot/scripts/ui/garage_bench.gd).
- [Manifeste Web](godot3d/build.json) de Godot 4.7.2. Empreinte des sources `b45ecc7b1d7f3c2fd826087fe4cd1e8787f6dc82c44f33dcb092920893f56cdd`, paquet de 19 369 484 octets. Vérifier la version réellement servie sur [Vercel](https://mecha-overdrive.vercel.app/godot3d/build.json) avant de comparer deux builds.

## Prochaine passe

1. Chronométrer le premier départ et le second sur la même piste avec la même grille, cache froid puis chaud. Mesurer séparément la construction du circuit, des huit véhicules et le premier rendu WebGL. Un intervalle de 10,13 s entre images a été observé dans Chrome automatisé en local. Reproduire sur GPU et téléphone avant de conclure. Contrôler aussi le son stéréo et les commandes en paysage.
2. Étendre le [test à huit Pods](godot/tests/pod_pack_test.gd) au-delà de la Faille Écarlate. Sur trois grilles avec objets, le réglage des armes et des frottements améliore le nombre d’arrivées en un tour de 14 à 24 sur 24. Sur trois tours, 23 des 24 Pods terminent. Comparer les contacts, les abandons, les temps par tour et les trajectoires aux deux ateliers avec et sans objets. Conserver le [test solo](godot/tests/ai_pace_test.gd) comme témoin. Il couvre trois profils, trois niveaux et huit pistes sur un Pod avec la graine 733.
3. Prototyper le contrat de K-17 sur l’Arc Polaire. Apprendre à refroidir un propulseur ou rejoindre l’atelier. Vérifier que la récompense persiste après fermeture et ne se cumule pas en rejouant.

## Contrôles de reprise

Suivre les commandes de [la branche Godot](godot/README.md) et les suites du [workflow](.github/workflows/quality.yml) dans un profil de test. Vérifier le banc Pannes, le cockpit, l’atelier, le bilan et le retour à une Coupe après rechargement. Lancer `npm run qa` et `npm run progress`. Après tout changement des sources exportées, régénérer le Web et son manifeste avant publication. Contrôler ensuite les empreintes des fichiers servis et l’ouverture du tableau depuis le site.
