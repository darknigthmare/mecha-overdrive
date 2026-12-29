# Avant la grille · 2.29.0

## Du stand à la course

Dans le prologue, **Entrée** ou **A** passe au tableau suivant. **Échap** ou **B** rejoint directement le stand. Le récit présente les Portes du Nexus, Mara Vex et la place que vous propose le Hangar 08.

Sur l’accueil, votre nom et votre solde apparaissent en haut à droite. Sous le repère du casque, vous retrouvez le port où vous êtes amarré et la machine équipée. La sélection orange indique quelle commande répondra à la validation. Le son du relais suit le volume des effets et celui du jeu.

| Action | Clavier ou souris | Manette | Écran tactile |
|---|---|---|---|
| Choisir une destination | Flèches ou survol | Croix directionnelle | Toucher la destination |
| Valider | Entrée ou clic | A | Toucher |
| Accéder à l’inspection ou la refermer | I | Y | Inspection 3D ou Retour |
| Revenir | Échap | B | Retour |
| Tourner dans l’inspection | J, L ou glisser | LB, RB ou stick droit horizontal | Glisser sur le modèle |
| Rapprocher la caméra | Molette | Stick droit vertical | Écarter deux doigts |

**Reprendre** apparaît en tête si un championnat est en cours. L’indication de manche permet de repérer le bon départ. **Nexus TV** rejoint la barre du bas si une course est enregistrée. Sur le Web, **Hors ligne** renseigne sur la copie locale.

### Quelle différence entre les trois vues ?

- **Combinaison** montre le port du harnais, les épaulières, les gants, les genouillères et les bottes. Tournez le pilote pour inspecter les attaches dans son dos.
- **Portrait** rapproche la caméra de la tête. Observez les reflets dans l’œil et l’ouverture de la mâchoire. Les six pilotes gardent leur anatomie et leurs ornements.
- **Mécha** place sur le plateau le châssis monté à l’atelier avec la peinture et les pièces de votre sauvegarde. Le cadrage est calculé d’après le volume de la machine.

Le code de la [cabine](../godot/scripts/ui/stand_showroom.gd) crée une scène 3D isolée à l’ouverture. Elle est libérée à la sortie. L’inspection ne facture aucune pièce et ne modifie aucun réglage. Pour changer de tenue ou de machine, utilisez **Atelier**. Le pilote casqué de l’accueil est une illustration fixe sous une lumière animée. Il ne reflète pas les personnalisations.

### Lire la piste

Dans **Jouer**, passez sur les quatre formats pour comparer leurs règles. Un repère orange parcourt le circuit d’exemple et son profil. La longueur correspond à un tour. L’amplitude verticale est la différence entre le point le plus haut et le point le plus bas. Le choix du format n’impose pas le circuit montré.

Le [tracé](../godot/scripts/ui/stand_route.gd) utilise 256 intervalles à distance régulière sur la courbe de conduite. La vue en plan est inclinée pour révéler le relief. Le repère sert à se situer, sa vitesse ne représente pas un record. Les vues de catégories et de circuits conservent les commandes de course et le retour à l’étape précédente.

### À pied et en ville

Dans **Hangar à pied**, ouvrez le plan et visez une adresse. Les chevrons suivent les rampes et la flèche ambre indique comment rejoindre le prochain virage si le chemin sort du champ. En ville, approchez un comptoir et suivez le losange jusqu’à la commande d’interaction. Pendant une course urbaine, la visière indique la prochaine recharge, le côté de la voie, les places et la vitesse.

## Réglages et périmètre

Le contraste renforcé assombrit les surfaces derrière les textes. Les grands caractères et la réduction des mouvements s’appliquent à l’accueil, au choix du format et à la cabine. En mouvement réduit, le projecteur reste fixe et la caméra ne pivote que sur commande. Un petit écran ou le niveau de rendu économique réduit la définition de la cabine. L’écran de course reste conçu pour le paysage.

Les pilotes restent stylisés. La marche et le visage sont animés par le moteur. La pose des doigts est sculptée. La géométrie lointaine est volontairement allégée. Les vérifications WebGL sur logiciel ne donnent aucune mesure fiable du coût sur téléphone ou carte graphique de jeu.

[Silhouettes](SILHOUETTES_229.md) · [Visages](VISAGES_229.md) · [Visière](VISEUR_229.md) · [Tour du hangar](PISTE_228.md) · [Guide illustré](guide-circuit-zero.html#stand229)

## Priorités de finition après cette version

| Chantier | Vérification à viser |
|---|---|
| Pilote et cockpit | Retrouver la combinaison et les marquages jusque sur le casque de l’accueil. Vérifier les mains sur les commandes à chaque extrême du braquage, puis le passage à pied. |
| Animation des équipages | Adapter la prise des doigts à la poignée de chaque outil. Vérifier les contacts des semelles sur les rampes et l’absence de glissement pendant le transfert d’une caisse. |
| Visages | Diriger les yeux vers l’interlocuteur, synchroniser les lèvres avec la parole et tester les profils, la lumière rasante et les six morphologies. |
| Continuité des commandes | Reprendre le langage visuel du stand dans les fiches de contrats, les boutiques et les résultats. Vérifier qu’une manette seule suffit pour acheter une pièce, la monter et repartir. |
| Performance et son | Mesurer temps d’image et mémoire après trois manches sur PC, Android et iOS, puis contrôler la lisibilité des alertes de surchauffe au casque et sur haut-parleur. |
| Prise en main | Suivre les essais de cinq nouveaux joueurs sur un profil vierge. Observer ce qu’ils comprennent de la reprise, du plan des quais et des critères de qualification sans intervention. |

Le [suivi du projet](PROGRESSION.md) distingue les contrôles de contenu des essais sur appareils et avec des joueurs. Une vérification automatisée ne remplace pas ces essais.
