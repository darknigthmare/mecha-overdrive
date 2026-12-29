# Au ras de la piste · 2.28.0

## Une visite de Meridian

1. **Hangar à pied**. Appuyez deux fois sur **V** et reculez de quelques pas. Suivez la caisse du Hangar 08, du socle au support suspendu. Les quatre [ponts roulants](QUAIS_228.md) se relaient en travers de l’allée.
2. **Plan → Ville**. Franchissez la porte puis rejoignez **Arcade**. Les deux vitrines abritent quatre bornes. Le manche reste devant l’écran même quand la caméra tourne. Le [marché de nuit](VITRINES_228.md) change d’aspect après une halte à l’hôtel.
3. **Circuit → Prendre le départ**. Dans la courbe, regardez la ligne ambre et ivoire en haut de la glissière. Le ruban suit désormais le relief du viaduc, avec des joints perpendiculaires à la route. Les grands chevrons jaunes au sol montrent le côté de la recharge.
4. **Résultats → Revoir la course**. Appuyez sur **T**, choisissez un temps fort puis reculez de cinq secondes. Comparez les trajectoires avant le choc. La commande **P** permet de revoir le même passage depuis le poste qui filme un autre pilote.
5. **Banc d’essai**. Regardez les [volets arrière](REFROIDISSEMENT_228.md) pendant une accélération franche. Dans les épreuves où la température des propulseurs est simulée séparément, chaque côté peut rester ouvert à un angle différent.

## Commandes

| Situation | Commande | Effet |
|---|---|---|
| À pied dans le hangar ou le quartier | V ou bouton de vue | Suivi, vue haute, vue à l’épaule, retour au suivi |
| Vue à l’épaule | J et L ou glissement | Pivoter autour du pilote. Un glissement vertical règle aussi la hauteur. |
| Vue à l’épaule | Flèches, ZQSD ou WASD | Marcher dans le sens du regard |
| Vue à l’épaule | Appui bref au sol | Rejoindre le point indiqué avec le calcul d’itinéraire habituel |
| Film urbain | T ou TV | Activer le suivi depuis les bords de piste, revenir à la vue précédente |
| Film en mode TV | V ou Retour vue | Reprendre le suivi, le plan ou le drone utilisé avant la TV |
| Film urbain | P, Espace, R | Changer de pilote, suspendre, changer de vitesse |

Le bouton TV est réservé au [film de la visite en cours](REPLAY_URBAIN_227.md). Avec les mouvements réduits, le plan reste fixe et la commande TV est masquée. Les réglages de confort et le mode Éco conservent les repères visuels des quais. Le passage à la vue rapprochée reste volontaire.

## Comment fonctionne le cadrage

Le [bras de caméra](../godot/scripts/visual/walk_camera.gd) raccourcit sa portée avant de traverser un obstacle. Une marge supplémentaire sépare la caméra du mur. À courte distance, l’objectif monte et le champ s’élargit. Le pilote garde ainsi la direction choisie au passage de la porte du belvédère. Un mouvement d’au moins douze pixels dans l’interface annule la sélection au sol, même si le doigt revient à son point de départ.

Chaque tracé place [huit postes](../godot/scripts/visual/trackside_cameras.gd) au-dessus de ses bords. La hauteur de chaque poste dépend du relief le plus élevé de son secteur. Le passage d’une caméra à la suivante dépend de la distance parcourue par le mécha suivi. Revenir au même instant redonne le même poste, la même orientation et la même focale. Le toit et les traverses de la galerie s’effacent ensemble pour dégager la vue.

## Matériaux et géométrie

Les six tronçons du [viaduc](../godot/scripts/visual/viaduct.gd) se mettent en place au départ. Le profil de sortie d’une dalle sert aussi de profil d’entrée à la suivante. Plateau, chants, dessous, épaules et glissières se raccordent, y compris au retour sur la ligne de départ. Le [matériau](../godot/scripts/visual/pit_surface.gdshader) suit la distance sur le tracé pour placer les joints, les fixations et les fentes de drainage. Les détails plus petits qu’un pixel s’estompent à distance.

Sous les vaisseaux, les dalles reprennent la couleur des rails lumineux et présentent des fixations aux angles. En ville, deux sources de lumière se répartissent les huit devantures. L’intensité baisse lorsque le pilote s’éloigne de l’enseigne. En Éco, seule la rangée la plus proche reste éclairée par une lampe. Le rendu de la chaussée utilise les emplacements et les couleurs réels des commerces.

Ces ajouts conservent les huit tracés, les chronos, les prix et les sauvegardes. Ils n’ajoutent aucune dépendance réseau au jeu autonome.
