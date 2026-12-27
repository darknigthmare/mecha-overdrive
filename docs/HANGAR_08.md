# Hangar 08 · Du quai à la grille

**MECHA OVERDRIVE · Circuit Zero · Édition Godot 3D · 2.19.0**

[Bible du jeu](BIBLE_DU_JEU.md) · [Commerce et remise en état](COMMERCES_219.md) · [Les huit choix de trajectoire](TRACES_219.md) · [Les Convois libres](CONVOIS_LIBRES.md)

## Première visite

Depuis l’accueil, choisissez **Hangar à pied**. Vous apparaissez devant le quai 01, dans la combinaison du pilote associé à votre mécha. Un cercle jaune vous repère au sol. À gauche, Rook Calder prépare ses moteurs. Derrière vous, la rue des ateliers dessert deux commerces et le PC de piste.

Pour un premier essai, allez voir **Rook au quai 02**. Parlez-lui au pied de la rampe ou entrez par l’arrière et traversez la soute jusqu’au cercle lumineux de la cabine. Rook explique comment il aborde le palan de la Fonderie Néon. Choisissez **Rejoindre la grille** pour essayer son conseil en course rapide. La grille mélange les châssis, les avaries sont actives et les adversaires roulent en difficulté Pilote.

Au premier tour, dépensez le boost avant le palan et cherchez le losange bleu à gauche. Au deuxième, gardez votre réserve et suivez les chevrons jaunes à droite, gaz ouverts et boost relâché. Comparez la place gagnée en sortie et l’énergie qui vous reste pour le prochain dépassement.

## Circuler dans le hangar

La zone à pied mesure **94 × 49 m**. Les quais, les soutes, les cabines et la rue des ateliers communiquent sans changement de scène. Les courses et l’atelier de réglage s’ouvrent séparément. En revenant de l’un ou de l’autre, vous retrouvez votre point de départ sur le quai. Quitter les quais pour l’accueil réinitialise la position de visite.

| Action | Commande |
|---|---|
| Marcher et courir | Flèches, ZQSD ou WASD. Maintenez Maj pour courir. |
| Se déplacer à la souris ou au toucher | Désignez un point au sol. Le pilote contourne les obstacles. |
| S’orienter | **V** alterne la vue de suivi et la vue haute. La caméra de suivi se rapproche dans les soutes. |
| Rejoindre un lieu | **M** ouvre le plan. Choisissez une cabine, un commerce, le PC de piste ou l’atelier de votre mécha. Une direction reprend la main pendant le trajet. |
| Interagir | **E** ou le bouton qui apparaît près de la personne, du comptoir ou de la console. |
| Revenir | **Échap** ou **Retour**. Au comptoir, une confirmation en cours s’annule avant la fermeture du stand. |

### Quatre vaisseaux à visiter

Face aux rampes, les quais se présentent de gauche à droite dans l’ordre **02, 01, 03, 04**. Chacun a une soute ouverte, un mécanicien au travail, un rail de chargement et une cabine équipée de deux sièges et d’un écran de télémétrie.

| Quai | Repère visuel | Décision proposée |
|---|---|---|
| 02 · Rook Calder, Free Relay | Réservoirs apparents, doubles tuyères et cylindres de fonderie | À la Fonderie, faut-il refaire sa réserve ou garder sa place au palan ? |
| 01 · Hangar 08 | Deux turbines carénées et une caisse à outils suspendue | Le responsable de rampe ouvre l’atelier. La table de navigation en cabine permet de choisir une des huit pistes. |
| 03 · Iris Quell, Argon Vector | Ailes en flèche et chargement d’ailettes | À Couronne Tempête, préparer le changement d’appui avant les pylônes ou rester à droite pour la recharge. |
| 04 · Mara Vex, Meridian Apex | Dérives hautes, blindage sombre et propulseur suspendu | Sur Circuit Zero, refroidir le moteur à gauche pour garder du boost à l’approche de la lave. |

Six agents traversent les quais, dont deux chargés de colis. Les responsables et les vendeurs restent près de leur poste. Les mécaniciens manipulent leurs outils pendant que les chariots transportent la cargaison. L’option de mouvement réduit suspend les déplacements ambiants et les animations mécaniques. Les interventions sont visuelles. Seules vos décisions à l’atelier ou au comptoir changent l’équipement.

### Voir sa machine

Dans le plan, choisissez **Voir mon mécha au sol**. La plate-forme à l’ouest de la boutique présente le châssis actif, sa peinture, ses pièces et sa locomotion. Faites-en le tour, puis approchez-vous du cercle jaune pour ouvrir les réglages. Le retour vous ramène au même endroit. Le siège est vide tant que le pilote marche à côté de la machine.

### Une pièce neuve ou une pièce à reprendre

Le comptoir **Pièces neuves** permet de comparer les modules compatibles avec le châssis actif. À **La casse**, deux références sont proposées. Inspectez la pièce, ramenez le capteur au centre, puis confirmez le prix réduit de 30 %. Sur un Bipède lourd, un Relais Tactique récupéré à 1 155 CR économise 495 CR sur le neuf, à performances égales.

L’achat ajoute la pièce au stock commun. **Monter** l’installe gratuitement sur la machine compatible. L’ancien module reste disponible. Les arrivages changent par tranches de 500 CR gagnés. Fermer puis rouvrir l’échoppe conserve l’arrivage. Les pièces prêtées pendant les Convois libres suivent leur propre règlement.

Le **PC de piste** donne les mêmes indications de trajectoire que les consoles de bord. Faites défiler les huit pistes. **Régler mon mécha** ouvre l’atelier. Pour une modification rapide depuis l’accueil, choisissez directement **Atelier**. La visite reste facultative.

## Trois améliorations proposées

Ces pistes restent à développer. Chacune peut être essayée sur un seul quai et un seul circuit avant de l’étendre aux autres.

| Priorité | Situation à prototyper | Ce que l’essai doit vérifier |
|---|---|---|
| 1 · Un retour de course qui se voit | Après un choc à droite, le mécanicien du quai 01 inspecterait la nacelle correspondante. Le pilote pourrait revoir l’impact sur Nexus TV, puis reproduire l’avarie au banc. | Le joueur identifie le côté touché et le geste de récupération. L’animation se termine sans attente imposée ni frais de réparation. |
| 2 · Apprendre le tracé depuis la cabine | Sur la table de Rook, rejouer les quelques secondes avant le palan avec la réserve réelle du pilote. Montrer où commence le changement de voie, puis proposer un essai du secteur. | Au deuxième passage, le pilote choisit sa ligne avant le portique. L’essai isolé ne verse aucune prime et ne touche pas aux chronos. |
| 3 · Faire vivre l’arrivage | Quand le stock change, un manutentionnaire apporterait les deux pièces à la casse. Les caisses porteraient les mêmes références que les fiches du vendeur. | Le joueur repère un nouvel arrivage depuis le quai. Le vendeur reste accessible pendant le déchargement et rouvrir le jeu ne renouvelle pas le stock. |

## Références et vérification

L’[étude de conception](INSPIRATIONS_COURSE.md) rapproche la préparation dans le paddock de *Galactic Racer* et l’atelier de récupération d’*Episode I Racer*. Les [références G1, G2 et P1](INSPIRATIONS_COURSE.md#sources-de-conception) documentent ces principes. La promenade à pied entre les quatre navettes et le recentrage des capteurs sont propres à Circuit Zero.

[Essai des 132 trajets](../godot/tests/dock_walk_test.gd) · [Déplacement et plan](../godot/scripts/ui/dock_walk.gd) · [Agencement des quais](../godot/scripts/world/dock_deck.gd) · [Vaisseaux](../godot/scripts/world/dock_ship.gd) · [Essai des quatre soutes](../godot/tests/dock_ship_test.gd) · [Essai des commerces](../godot/tests/dock_shop_test.gd) · [Essai des trajectoires](../godot/tests/track_lines_test.gd)
