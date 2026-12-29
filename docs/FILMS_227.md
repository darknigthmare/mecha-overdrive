# Les traces d’armure dans Nexus TV · 2.27

Après une course sous la pluie à Tempest, ouvrez **Nexus TV** depuis le menu principal. Avancez jusqu’à l’arrivée, puis revenez sur la grille. Les gouttes, la boue et la hauteur des projections évoluent à nouveau pour chaque pilote. Le mode photo retrouve le même état au même instant, même après avoir quitté le jeu.

Les nouveaux films de circuit et de l’Atlas conservent les traces décrites dans [Armures et traces de course](ARMURES_226.md). Un film de la version 2.26 ou antérieure reste lisible. Ses coques n’ont pas d’historique à afficher. Le format du profil reste inchangé.

## De la course à la rediffusion

- Toutes les demi-secondes environ, chaque machine relève les valeurs affichées sur sa coque. Une dernière mesure couvre la fraction de seconde avant le drapeau. Le rejeu immédiat et le film enregistré utilisent les mêmes mesures.
- À chaque déplacement du curseur, la lecture cherche les deux mesures qui encadrent l’instant demandé et interpole leurs valeurs. Avant la première mesure, la coque est propre. Après la dernière, elle garde son état d’arrivée.
- La lecture agit uniquement sur les matériaux. Les réglages de conduite, le classement, les récompenses et la sauvegarde restent intacts. Le garage récupère les dépôts réels de fin de course, même après un retour au départ. Le rinçage au box reste indépendant du film.

## Format de l’archive

Le fichier local `user://nexus-tv.mor` conserve sa signature MOR1. Le champ facultatif `coats` de l’en-tête contient la version 1 et une liste `counts` ordonnée comme la grille. Zéro indique une machine sans enregistrement. Les mesures suivent les canaux de mouvement, dans le même ordre que la grille, et sont couvertes par la somme de contrôle du film.

| Octets par mesure | Donnée |
| --- | --- |
| 0 à 3 | Temps de course en secondes, flottant 32 bits |
| 4 à 7 | Eau, terre, neige et sel, au centième |
| 8 à 10 | Hauteur de projection, chaleur et cendres, au centième |

Une mesure occupe 11 octets. Sur 30 minutes à huit pilotes, le plafond est de 3 602 mesures par pilote, soit 316 976 octets supplémentaires hors en-tête. Le lecteur vérifie la version, les effectifs, les tailles exactes, l’ordre des temps, la cadence et la concordance avec l’arrivée. Chaque valeur tient entre 0 et 100, sauf la hauteur des projections qui atteint 107 dans les dunes. Une piste invalide à l’écriture laisse le film précédent intact.

## Vérification

Depuis la racine du dépôt, après import du projet, lancer `godot --headless --path godot --script res://tests/film_residue_test.gd`. Le test compare les paramètres des matériaux des huit machines après plusieurs sauts dans le temps. Il vérifie également le retour au garage, l’intégrité du profil, le cas de 30 minutes, les archives anciennes, les grilles partielles et le rejet des données mal formées même avec une somme de contrôle recalculée.
