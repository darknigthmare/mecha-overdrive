# L’écurie du quai 01

Montez dans votre navette et appuyez sur **G** ou touchez **Mon écurie** depuis la soute ou la cabine. Le bouton **Écurie** de la console donne accès au même panneau. Dans **Enseigne**, choisissez Hangar 08, Boussole, Forge bleue ou Arc Solaire. La plaque du vaisseau et les couleurs de l’équipe changent aussitôt. Vous pouvez changer d’enseigne gratuitement sans perdre vos recrutements ou vos coupes.

## Préparer une course

Dans **Effectif**, consultez une fiche puis confirmez le recrutement. Le tout premier contrat est offert, quel que soit le spécialiste. Les deux premiers postes libres sont pourvus automatiquement. Le personnel supplémentaire rejoint la réserve.

Pour changer de binôme, sélectionnez un titulaire, puis **Mettre en réserve**. Choisissez son remplaçant et **Affecter à bord**. Les deux titulaires préparent la machine de chaque côté de la rampe avec leurs outils. Le réglage de réduction des mouvements laisse les personnages à leur poste et arrête leurs gestes.

| Spécialiste | Poste | Tarif après le premier contrat | Objectif en service |
| --- | --- | ---: | --- |
| Inès Kall | Motoriste | 450 CR | Terminer deux courses d’au moins trois tours |
| Lenn Dor | Châssis | 620 CR | Conserver au moins 80 % du blindage à deux arrivées |
| Siva Mir | Télémétrie | 540 CR | Décrocher deux podiums |
| Orin Tal | Transmission | 680 CR | Terminer deux courses avec les avaries actives et les deux moteurs intacts à l’arrivée |
| Zay Cort | Cartographie | 590 CR | Terminer trois courses sur un parcours court, long ou technique |
| Anya Li | Stratégie | 780 CR | Gagner avec huit partants ou plus |

Seuls les deux titulaires progressent. La réserve conserve les objectifs en cours. Les réparations en piste comptent pour Orin. Une pointe de chauffe temporaire ne pénalise pas le contrat. Par exemple, avec Siva et Anya à bord, une victoire à huit valide immédiatement le contrat d’Anya et le premier podium de Siva.

Une fois l’objectif atteint, choisissez **Retirer 320 CR** sur la fiche. Cette prime unique reste disponible même après un passage en réserve. Les prix de course et le comportement de la machine restent inchangés.

## Consulter Noor

Noor, l’ingénieure de bord, reste présente dès la première visite. Dans **Ingénieure**, interrogez-la sur votre châssis équipé, le circuit local ou les préparatifs en cours. Son diagnostic utilise les caractéristiques des pièces montées. Le conseil de piste porte sur le tracé principal du lieu visité. Chaque titulaire apporte son propre conseil de préparation.

## Exposer une coupe

Une arrivée sur le podium en course rapide, Grand Prix ou élimination donne une coupe de bronze, d’argent ou d’or selon le classement. **Vitrine** conserve le meilleur résultat sur chaque tracé des huit destinations, soit 32 emplacements. Une arrivée de rang inférieur ne remplace jamais une coupe plus précieuse. Les titres des onze championnats sont suivis séparément à la clôture du classement général.

La première coupe apparaît automatiquement dans la cabine. Pour la remplacer, parcourez la vitrine et sélectionnez une autre récompense acquise. Une amélioration sur le parcours exposé remplace le métal sur le socle.

Les abandons et les éliminations du pilote ne valident aucun podium ni mission de spécialiste. Les convois, opérations K-17, duels, essais et contre-la-montre restent hors du programme. Une ancienne sauvegarde conserve ses statistiques de carrière et commence avec une vitrine vide, car elle ne contient pas le détail vérifiable de chaque podium par variante.

## Vérification

Depuis le dossier du jeu, lancez le [test d’écurie](../godot/tests/dock_team_test.gd) avec Godot 4 en mode sans affichage.

```sh
godot --headless --path godot --script res://tests/dock_team_test.gd
```

Le test couvre les affectations, le paiement unique, les résultats éligibles, les coupes, la persistance, les gestes dans la soute et la navigation dans le panneau. Une tentative d’écriture volontairement refusée vérifie que le solde et l’effectif restent cohérents si la sauvegarde échoue.
