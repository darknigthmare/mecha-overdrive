# Pilotes en suspension · 2.31

Dans le groupe **En suspension**, les six silhouettes ont leur propre façon de saisir les commandes. La physique du véhicule, le coût de la licence et le score restent identiques. La couleur d’écurie apparaît sur les attaches de chaque pilote ou sur le relais du banc.

| Pilote | Comment il se déplace | Au test des commandes | À la radio |
|---|---|---|---|
| Aélis · Eïra | Les deux ailes frangées battent et la queue fourchue corrige le cap. | Les ailes fléchissent vers les membranes latérales. | Les lobes sensibles s’écartent et la balise dorsale se soulève. |
| Ophyre · Ulm | Les huit bras ondulent sous la coquille spiralée. | Les bras antérieurs avancent en premier, puis leurs extrémités se courbent. | Les bras s’ouvrent autour du récepteur. |
| Sériel · Voa | Les contractions de la cloche entraînent les rubans. | Les filaments avancent vers les contacts. | Le noyau corail se dilate sous la cloche. |
| Kélide · Oss | Une onde passe d’un rayon au suivant. | Les cinq rayons se rabattent vers la couronne de pression. | L’œil central s’avance au milieu des filaments. |
| Nébril · Miiri | Deux bancs tournent en sens opposés autour d’un relais bleu. | Le banc se resserre autour du relais commun. | Le relais et le rayon des deux orbites augmentent. |
| Vélume · Lyss | Les nageoires foliacées battent et la queue bascule. | La crête se déploie et la spirale de la queue se resserre. | Le museau se relève et les crêtes s’ouvrent. |

## Rendu

Les pilotes sont des modèles procéduraux Godot. Le dôme de Voa utilise une surface opaque brillante avec une ouverture sous la cloche. Le noyau se voit par cette ouverture. Le rendu ne simule ni réfraction ni transparence volumétrique. Chez Miiri, chaque petit poisson accompagne un adulte sur le même maillage. Le groupe détaillé montre 32 poissons, la silhouette distante en conserve 16.

Le modèle détaillé regroupe les éléments qui bougent ensemble sur une surface par articulation visible. Les mouvements changent les transformations locales sans reconstruire les sommets. La version compacte fusionne le corps dans sa pose de repos. Le déplacement global et la réponse lumineuse à la radio restent gérés par `xeno_form.gd`.

| ID | Pilote | Pivots détaillés | Triangles détaillés | Triangles compacts |
|---|---|---:|---:|---:|
| 12 | Eïra | 7 | 16 684 | 866 |
| 13 | Ulm | 18 | 37 286 | 1 490 |
| 14 | Voa | 13 | 22 522 | 1 204 |
| 15 | Oss | 17 | 27 376 | 1 190 |
| 16 | Miiri | 20 | 25 276 | 1 038 |
| 17 | Lyss | 11 | 18 054 | 670 |

Mesures des corps seuls sous Godot 4.7.2. Les commandes de cockpit à la première personne ont leur propre géométrie dans `xeno_seat.gd`.

## Vérification

Depuis la racine du dépôt avec Godot 4.7.2 dans le chemin d’exécution, lancer le test de silhouettes.

```sh
godot --headless --path godot --script tests/xeno_pelagic_test.gd
```

Le test vérifie les budgets de géométrie, le cadrage de référence et les réponses distinctes au mouvement, au pilotage et à la radio. Il contrôle aussi la position des sommets pendant quatre secondes de manipulation. Pour l’inspection visuelle, faire tourner Eïra de trois quarts pour voir le dessus des ailes et Ulm de profil pour suivre la spirale de la coquille.
