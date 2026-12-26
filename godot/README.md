# MECHA OVERDRIVE — édition Godot 3D

Cette arborescence contient l’édition principale **2.13.0** de **MECHA OVERDRIVE: Circuit Zero**, développée pour **Godot 4.7.2** en GDScript et 3D procédurale détaillée.

## Ouvrir le projet

Dans le gestionnaire de projets Godot :

1. choisir **Importer** ;
2. sélectionner `godot/project.godot` ;
3. ouvrir le projet ;
4. lancer le projet avec `F5`.

La scène principale configurée est `res://scenes/app.tscn`.

Depuis la racine du dépôt :

```bash
godot --editor --path godot
godot --path godot
```

Sous Windows, remplacez `godot` par le chemin de `Godot_v4.7.2-stable_win64.exe` ou de la variante console.

## Navigation et vérification

Depuis l’accueil, **Jouer** sépare épreuve, catégorie, circuit et briefing. Seules les courses Open acceptent plusieurs catégories. Dans le hangar, les sept tiroirs laissent le modèle visible pendant les essais. Les vignettes du catalogue sont des illustrations. Le hangar affiche la géométrie réellement équipée.

La [bible](../docs/BIBLE_DU_JEU.md) et le [tableau de progression](../docs/PROGRESSION.md) distinguent le contenu livré des extensions envisagées.

```bash
godot --headless --path godot --script res://tests/menu_flow_test.gd
godot --headless --path godot --script res://tests/career_integrity_test.gd
godot --path godot --resolution 1280x720 --script res://tests/commercial_visual_capture.gd
```

## 2.13.0 · Le relais de K-17

- **Jouer ou Carrière → Contrats de K-17** ouvre trois missions solo de deux tours. Le profil v6 conserve leur progression. Les primes uniques totalisent 2 700 CR et la dernière mission débloque la teinte Givre.
- **Hangar → Essais → Pannes** permet de comparer les deux côtés après un choc puis de suivre la remise en place des pièces en 0,96 s.
- **Options → Ombres en piste** permet de changer le réglage par défaut. Le Web utilise les ombres de contact et le natif les ombres dynamiques. La [revue 2.13.0](../docs/audits/2.13.0.md) détaille les mesures de préparation par étapes.

Depuis la racine du dépôt, ces trois commandes vérifient les contrats, les animations des avaries et les deux premières secondes d’une grille par catégorie.

```bash
godot --headless --path godot --script res://tests/k17_contract_test.gd
godot --headless --path godot --script res://tests/impact_rig_test.gd
godot --headless --path godot --script res://tests/category_pack_test.gd -- --quick
```

Retirez `-- --quick` pour reproduire les [80 grilles de huit pilotes](../docs/audits/2.13.0-grilles.md), soit un tour par catégorie et par circuit. Remplacez-le par `-- --endurance` pour trois tours sur dix grilles ou par `-- --endurance --control` pour répéter ce dernier essai sans objets.

## Contenu

- **10 catégories de course** : Pod, Cycle, Rouleur, Bipède lourd, Tripode, Quadrupède, Hexapode, Octopode, Hover et Land Speeder ;
- **4 modes** : Course rapide, Contre-la-montre, Élimination et Grand Prix ;
- **8 circuits homologués de 35 à 42 m** : Fonderie Néon, Faille Écarlate, Arc Polaire, Cimetière Orbital, Canopée d’Azura, Couronne Tempête, Tranchée Hadale et Circuit Zero ;
- **11 championnats** : dix coupes strictement mono-catégorie et le Grand Open des Huit Mondes ;
- **18 modules** répartis entre noyau, mobilité et utilitaire, avec affinités de division, coûts et silhouettes dédiées ;
- **500 configurations de locomotion** : 50 par châssis, issues de dix technologies et cinq géométries, avec aperçu et statistiques réelles ;
- garage plein écran avec vrai modèle 3D, HUD translucide, rotation, pincement, cadrage persistant et équipe mécano animée ;
- **8 objets** de combat/mobilité ;
- grilles limitées au châssis/catégorie actif par défaut, mélange des dix catégories uniquement en Open explicite ;
- garage, peintures, améliorations, codex, HUD, résultats et progression ;
- **36 images OpenAI** sur méchas, cockpits, pistes, décors, introduction et équipe mécano ;
- Grand Tour intergalactique, Mara Vex, onglet des dix pilotes, briefing, compte à rebours, arrivée, podium et épilogue ;
- commandes tactiles multitouch à dix actions et IA profilée avec anticipation, danger, trafic et objets contextuels ;
- grille de départ 2 × 4, contacts et dépassements IA tenant compte des gabarits ;
- circuits et silhouettes construits à l’exécution avec les primitives Godot.

Les classes **Série**, **Préparé** et **Prototype** imposent leurs politiques de modules et leurs plafonds d’amélioration. Chaque châssis conserve 50 montages modulaires, mais sa catégorie reste celle du cadre. Les dix coupes dédiées utilisent des rosters stables de huit concurrents de la même catégorie ; le Grand Open mélange explicitement les dix catégories sur huit manches et se termine exclusivement sur Circuit Zero.

## Contrôles

| Action | Clavier | Manette |
|---|---|---|
| Accélérer | `Z`, `W`, `↑` | `RB` |
| Freiner | `S`, `↓` | `LB` |
| Diriger | `Q`/`D`, `A`/`D`, `←`/`→` | stick gauche |
| Dérive | `Ctrl`, `C` | `B` |
| Surcharge | `Maj`, `X` | `X` |
| Objet | `Espace`, `E`, `Entrée` | `A` |
| Recalage | `R` | — |
| Basculer TPS / cockpit | `V`, `Tab` | `Y` |
| Pause | `Échap`, `P` | `Start` |

## Sauvegarde v6

`SaveSystem` enregistre le profil dans :

```text
user://mecha_overdrive_profile.json
```

Le profil conserve le pilote, les crédits, le châssis, les peintures, les améliorations, l’inventaire de modules possédés, les loadouts modulaires, les locomotions, la vue TPS/cockpit, les records, les statistiques et le championnat enrichi : coupe, catégorie exacte, règlement dédié/Open, classe, roster stable et points. Les profils v2 à v5 migrent vers le schéma v6 en conservant les modules historiques et en installant la locomotion constructeur si nécessaire. Les anciennes grilles de division sont remappées vers la Coupe du châssis actif ; une coupe v3 ne peut toujours pas réécrire ses règles canoniques. Le garage applique achat, peinture, locomotion et équipement dans une transaction unique avec retour arrière sur échec. L’écriture utilise un fichier temporaire et un backup restaurable. Une course DNF ne peut pas créer de record ni verser de récompense.

Le chemin absolu de `user://` dépend du système ; Godot permet de l’ouvrir depuis l’éditeur via **Projet > Ouvrir le dossier de données utilisateur**.

## Tests

Depuis la racine du dépôt, le contrat statique peut être contrôlé sans Godot :

```bash
node tools/validate-godot.mjs
```

Pour forcer l’import et le parse avec le moteur réel :

```bash
godot --headless --path godot --editor --quit
```

Puis lancer le smoke test :

```bash
godot --headless --path godot --script res://tests/smoke_test.gd
```

Puis le contrat des dix catégories :

```bash
godot --headless --path godot --script res://tests/race_category_test.gd
```

Puis le flux de la vraie application :

```bash
godot --headless --path godot --script res://tests/runtime_flow_test.gd
```

Puis les contrats spécialisés :

```bash
godot --headless --path godot --script res://tests/gameplay_safety_test.gd
godot --headless --path godot --script res://tests/garage_preview_test.gd
godot --headless --path godot --script res://tests/mecha_detail_test.gd
godot --headless --path godot --script res://tests/mecha_animation_test.gd
godot --headless --path godot --script res://tests/track_scenery_production_test.gd
```

Le smoke contrôle le contrat général. `race_category_test.gd` vérifie les dix signatures physiques uniques, les 50 variantes de chaque catégorie, les dix Coupes fermées et l’unique Open explicite. Le flux runtime vérifie le parcours réel. Les suites spécialisées couvrent sauvegarde v6, chaussées/gabarits/grille/contacts/difficulté/DNF, garage plein écran, budgets meshes/triangles, animations par locomotion et huit décors multi-LOD. Les résultats confirmés sont consignés dans [`../docs/QA_REPORT.md`](../docs/QA_REPORT.md).

## Organisation

```text
godot/
├── project.godot
├── assets/
│   └── textures/openai/  vingt-et-un PNG et manifeste de provenance
├── scenes/
│   ├── app.tscn
│   ├── main_menu.tscn
│   ├── garage.tscn
│   ├── codex.tscn
│   └── results.tscn
├── scripts/
│   ├── data/       catalogue canonique
│   ├── systems/    sauvegarde et session
│   ├── world/      génération des circuits
│   ├── mecha/      silhouettes et animation
│   ├── race/       simulation et orchestration
│   ├── ui/         écrans et HUD
│   ├── audio/      feedback procédural
│   └── visual/     matériaux OpenAI, modules et profils de circuit
└── tests/
    ├── gameplay_safety_test.gd
    ├── garage_preview_test.gd
    ├── mecha_animation_test.gd
    ├── mecha_detail_test.gd
    ├── race_category_test.gd
    ├── smoke_test.gd
    ├── track_scenery_production_test.gd
    └── runtime_flow_test.gd
```

## Export Web reproductible

Le preset `Web` mono-thread produit l’application dans `../godot3d/`. Les templates d’export officiels Godot 4.7.2 doivent être installés :

```bash
godot --headless --path godot --export-release Web ../godot3d/mecha-overdrive.html
npm run stamp:godot-web
npm run validate
```

Le manifeste `godot3d/build.json` contient l’empreinte des sources et de chaque artefact. Toute modification du projet exige donc un nouvel export et un nouveau stamp avant publication.

L’export Web cible les ordinateurs et mobiles compatibles WebGL2, avec clavier, manette ou commandes tactiles selon l’appareil. L’édition compagnon à la racine conserve en plus son mode PWA hors ligne.

## Frontière avec l’édition web

L’application web à la racine n’est pas un export de ce projet. Elle possède huit châssis et sa propre sauvegarde `localStorage` v1. `godot3d/` est, lui, l’export navigateur exact de cette édition principale. Vercel publie les deux éditions sous le même domaine sans fusionner leurs sauvegardes.
