# Le retour au box · 2.27

Après une manche immersive dans les dunes, rentrez par la voie des stands et immobilisez le mécha dans le cadre jaune. Les mécaniciens quittent le bord de piste et consultent leurs terminaux. Si la coque porte encore des [traces de course](ARMURES_226.md), une rampe volante descend au-dessus du châssis. Vous pouvez rejoindre le podium à tout moment.

Les deux ventilateurs portent trois buses, dont deux pivotent. La rampe s’adapte aux dimensions des plaques peintes. Elle suit le rinçage de l’avant vers l’arrière pendant 2,8 secondes. L’eau entraîne le sable, le sel, la neige ou les cendres vers les grilles latérales. Les reflets de la rampe s’estompent avec le retrait de l’eau pendant 2,4 secondes.

## Les trois situations

- **Retour après une course.** Si une réparation est prévue, son décompte de dix secondes commence à l’arrêt. Les soudeurs tiennent leurs torches à l’écart pendant le jet puis interviennent sur la plaque abîmée. Chaque projection part du contact entre le faisceau et la coque.
- **Quai libre.** Au retour direct sur le quai, approchez-vous de la plate-forme « Mon mécha ». Un technicien suit l’opération depuis le bord de la dalle. Le lavage et la réparation avancent à moins de neuf mètres du centre, tant que les commandes du pilote restent affichées. S’éloigner ou ouvrir la carte suspend le travail. Remonter le même châssis dans cette scène conserve la progression du rinçage.
- **Visite des concurrents.** Dans les box de ligue, les équipes utilisent leurs télémètres ambrés pour examiner une plaque proche. Les mesures se décalent d’un technicien à l’autre. Une équipe peut aussi réparer ses propres dégâts. Elle ne reçoit aucun dépôt du joueur.

Le rinçage est cosmétique. Il ne modifie ni le chrono, ni les dégâts enregistrés, ni les crédits. La sortie du box reste libre. Aucune durée de lavage n’est ajoutée à la sauvegarde.

## Réglages et vérification

| Palier graphique | Gouttes par rampe | Étincelles par torche |
| --- | ---: | ---: |
| 0 | 0 | 0 |
| 1 | 24 | 6 |
| 2 | 64 | 12 |

Chaque effet utilise un groupe d’instances. Le palier peut changer en cours d’intervention. Avec la réduction des mouvements, la coque est nettoyée dès le premier pas du service. La rampe, ses projections et les balayages des télémètres disparaissent. Les techniciens adoptent une pose fixe.

Après import du projet, lancer `godot --headless --path godot --script res://tests/service_bay_test.gd` depuis la racine du dépôt. Le test couvre les dix châssis, le retour guidé, le passage du lavage à la soudure, la visite d’un concurrent, les pauses au quai, le remontage, les trois paliers et la réduction des mouvements. Pour une vérification visuelle, observer le reflet du collecteur sur la dalle à mi-lavage, puis les premières étincelles juste après la fermeture des buses.
