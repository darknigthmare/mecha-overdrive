# Visière du pilote · 2.29

## Rejoindre un comptoir

Ouvrez **Hangar à pied → Plan → Ville**. Le chemin cyan suit les points de passage calculés pour le pilote. Les chevrons blancs indiquent dans quel sens marcher. Une flèche ambre dans le compas indique le prochain tronçon, utile quand il faut quitter l’axe de la caméra. Le repère bleu au repos pointe au nord.

- Pour interrompre le guidage, marchez dans une direction ou choisissez un autre point au sol.
- En vue à l’épaule, pivotez avec **J** et **L**. Le guidage se recale sur la caméra sans changer de destination.
- En arrivant, le losange ambre relie le comptoir à sa commande. Touchez cette commande ou utilisez la touche d’action. Elle reste au même endroit à l’écran pendant que vous tournez.
- Les informations sur les livraisons, le lavage et les réparations restent en bas de l’écran. La visière s’efface devant le plan, la boutique et les fiches du port.

La [projection de la visière](../godot/scripts/ui/visor_hud.gd) tient compte du relief des rampes du belvédère et des limites du champ de vision. Elle ne dessine que les 34 prochains points au maximum. Le cercle du pilote au sol reste visible en vue haute. Les touches du plan, de la caméra et de l’action suivent la configuration du pilote. Les légendes passent à la manette dès le premier mouvement du stick ou la première pression d’un bouton. Les zones tactiles restent indépendantes du tracé.

## Lire la course urbaine

| Instrument | Lecture |
|---|---|
| Chrono et rang | Votre place sur quatre, le tour et le temps de course. Le temps reste à zéro avant le feu vert. |
| Radar | Le point blanc vous représente. La couleur des autres points suit la livrée des trois pilotes. L’ambre indique les deux recharges. |
| Guidage | La flèche indique de quel côté prendre la prochaine recharge. La ligne ambre progresse en approchant. À courte distance en ligne droite, un chevron apparaît au-dessus de la plaque. |
| Compteur | La vitesse s’affiche en km/h. L’arc se remplit en fonction de la vitesse maximale du châssis. Le repère ambre indique un boost en cours. |
| Charge et température | Deux barres indépendantes et chiffrées. La température vire au rouge au-delà de 80 %. À partir de 96 %, la visière signale la surchauffe qui empêche d’engager le boost. |

[Le compteur](../godot/scripts/ui/town_telemetry.gd) lit les données de la course active. Il ne modifie ni les seuils de vitesse et de chaleur, ni le classement, ni la physique. Le [test de visière](../godot/tests/visor_test.gd) vérifie les limites tactiles, les grands caractères, la projection et la reprise de contrôle.
