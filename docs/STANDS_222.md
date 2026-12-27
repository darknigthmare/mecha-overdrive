# Les arrêts aux stands

**MECHA OVERDRIVE · Circuit Zero · 2.22**

En **course rapide** avec avaries, choisissez au moins deux tours. Pour demander un arrêt, appuyez sur **P** ou touchez le bouton **Stands** dans le cockpit. Le premier appui sélectionne le refroidissement, le deuxième les propulseurs et le troisième la révision intégrale. Un quatrième appui annule la demande. Le bouton affiche le service retenu et sa durée. Utilisez **Échap** pour mettre la course en pause.

## Le bon moment pour entrer

Les stands fonctionnent aussi pendant la course du week-end. Demandez le passage avant de franchir la ligne. L'entrée se trouve 7 m après le départ, dès le début du deuxième tour. Vous pouvez encore vous arrêter à l'entrée du dernier tour. Les mécaniciens ne reçoivent aucun mécha sur la grille de départ.

La trajectoire devient automatique à l'entrée. Le mécha rejoint en 1,40 s le box de droite, au repère 42 m. Il reste immobile pendant le service puis rejoint la piste en 1,55 s au repère 76 m. Les adversaires continuent de courir. L'arrêt ne suspend jamais le chronomètre.

| Service | Travail effectué | Temps au box | Entrée et sortie comprises |
| --- | --- | ---: | ---: |
| Refroidir | Dissiper la chaleur du mécha et des moteurs, remplir le boost | 1,65 s | 4,60 s |
| Propulseurs | Restaurer les deux moteurs, en conservant la jauge de boost et la chaleur générale | 3,05 s | 6,00 s |
| Intégrale | Cumuler les deux opérations, restaurer le blindage et lever le brouillage électromagnétique | 4,85 s | 7,80 s |

Ces durées correspondent à l'équipe de base. Le cumul des arrêts dans le bilan compte le temps immobile au box. La perte réelle au classement dépend aussi de la vitesse à laquelle vous auriez parcouru les 69 m de cette voie.

## Choisir son équipe

Chaque spécialiste en service dans votre équipe du hangar réduit le temps d'immobilisation de 0,12 s. Deux spécialistes peuvent intervenir ensemble. Trois d'entre eux apportent un gain supplémentaire.

- **Inès Kall** gagne 0,38 s sur le refroidissement et la révision intégrale.
- **Orin Tal** gagne 0,55 s sur les propulseurs et la révision intégrale.
- **Lenn Dor** gagne 0,62 s sur la révision intégrale.

Avec Orin et Lenn, une révision intégrale demande 3,44 s au box, soit 6,39 s pour toute la manœuvre. Le bouton du cockpit arrondit la durée au dixième de seconde.

## Partager la voie

Un seul mécha peut occuper la voie à la fois. Si **Box occupé** apparaît, vous restez en piste et votre demande est reportée au tour suivant s'il reste une entrée possible. Une fois la voie engagée, le choix est verrouillé jusqu'à la sortie. Vous conservez votre objet, mais son utilisation reste suspendue pendant la manœuvre.

Les pilotes adverses privilégient la révision intégrale lorsque leur blindage est bas, puis la réparation si un propulseur passe sous 77 % de puissance. Ils peuvent aussi refroidir leur machine quand elle chauffe et que leur réserve de boost descend sous 35 %. Ils paient le temps de base. Leurs arrêts sont visibles dans les films, mais restent distincts de votre bilan personnel.

## Vérification

Depuis la racine du jeu, exécutez `godot --headless --path godot --script res://tests/pit_lane_test.gd`. Le test vérifie l'implantation des stands sur les 32 tracés, les trois interventions pour les joueurs et l'IA, l'occupation du box, les commandes, les durées, l'archivage et le retour arrière.
