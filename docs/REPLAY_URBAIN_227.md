# Revoir une course en ville · 2.27

Depuis la [version 2.28](PISTE_228.md), **T** active aussi la réalisation TV. **T** ou **V** rend la vue précédente.

Terminez les trois tours de l’un des [huit circuits urbains](RUES_225.md). Sur la fiche d’arrivée, choisissez **Revoir la course**. Le film commence au feu vert et s’arrête au passage de votre mécha sur la ligne. Vous pouvez aussi fermer la fiche, reprendre la visite à pied et retrouver le film dans **Circuit**.

## Examiner un incident

1. Choisissez **Temps fort suivant**. La lecture se met en pause au moment du contact, de la recharge ou de l’arrivée et sélectionne le pilote concerné. Sur la barre, les traits orange signalent les contacts, les jaunes vos recharges et les blancs les arrivées.
2. Faites glisser le curseur juste avant le choc. Choisissez **Vitesse ×0,25**, puis **Lecture**. Observez la chute de vitesse, la plaque qui se détache et les fragments qui retombent. Revenir avant le choc remet la plaque en place.
3. Passez en **Drone** pour comparer les trajectoires dans une épingle. Le nord reste en haut de l’écran. **Plan** montre tout le circuit. La bague turquoise indique le pilote sélectionné. **Suivi** replace la caméra derrière le mécha.
4. Appuyez sur **Résultats** pour retrouver votre classement, puis sur **Retour** pour reprendre la visite au même endroit. Les marques laissées au sol par la vraie course restent en place.

| Commande à l’écran | Clavier par défaut | Effet |
| --- | --- | --- |
| Pause, Lecture, Revoir | Espace | Immobiliser l’image, reprendre ou repartir du feu vert |
| Vitesse | R | Alterner entre ×1, ×0,5 et ×0,25 |
| −5 s, +5 s | Gauche, droite | Reculer ou avancer de cinq secondes sur une image fixe |
| Temps fort précédent, suivant | Page précédente, page suivante | Sélectionner un événement et son pilote |
| Pilote suivant | P | Passer d’un mécha à l’autre au même instant |
| Vue | V | Alterner entre suivi, plan et drone |
| Résultats | Échap | Revenir à la fiche d’arrivée |

Le curseur accepte la souris ou le doigt. Un deuxième doigt ne déplace pas le curseur pendant un glissement. La réduction des mouvements conserve le plan fixe, sans projection de fragments. Le pilote reste sélectionnable et les plaques endommagées restent visibles. Le grand texte s’applique aux commandes et aux relevés.

## Conservation du film

Le quartier garde un seul film en mémoire jusqu’au prochain départ ou à la sortie de la ville. Un abandon ou un dépassement du délai de 150 secondes ne crée aucun film. La lecture retrouve la livrée et l’éclairage de la course, même après une nuit à l’hôtel. En quittant le film, vous retrouvez l’heure actuelle du quartier. Les records, le profil et l’archive Nexus TV restent inchangés pendant la lecture.

À chaque pas de 1/60 s, le jeu relève les quatre positions, les appuis, les commandes, les jauges et le classement. Les positions intermédiaires sont interpolées. Les 9 002 images au maximum occupent moins de 2,2 Mio de données de mouvement. Le film garde aussi les temps forts, jusqu’à 16 traces de freinage et 144 impacts distincts sur les plaques. Les [dépôts d’armure](FILMS_227.md) suivent les mêmes mesures que dans Nexus TV. La lecture reconstruit les débris à partir de leur instant d’impact et de leur graine, sans relancer les pilotes automatiques.

## Vérification

Depuis la racine du dépôt, après import du projet, exécutez les tests avec Godot 4.7.2.

```sh
godot --headless --path godot --script res://tests/street_replay_test.gd
godot --headless --path godot --script res://tests/town_circuit_test.gd
godot --headless --path godot --script res://tests/dock_town_test.gd
godot --headless --path godot --script res://tests/footing_test.gd
```

Le test de relecture compare la position des quatre méchas dans chacune des huit villes, vérifie les changements de vue, la navigation tactile, la limite de durée, les retours avant un choc et la réouverture des rues. Il compare également les octets du profil avant et après deux lectures.
