# La porte Est et les huit belvédères

## Rejoindre la piste d’essai

Depuis **Hangar à pied**, ouvrez le **Plan** et choisissez **Belvédère**. Pour faire le trajet soi-même, longez les navettes vers la droite en passant devant celle de Mara Vex. Prenez la rampe marquée de chevrons après le quai 04. L’enseigne indique le quartier de l’escale. En haut ou en bas de la rampe, cherchez la balustrade côté piste. Le cercle lumineux repère le point d’observation. Le bouton **V** aide à lire les passages depuis le dessus.

L’extension rejoint directement le hangar sans écran de chargement. La zone s’étend désormais sur **138 × 49 m**, dont 44 m supplémentaires vers l’est. La rue centrale et les navettes ont conservé leurs emplacements. Le profil de la rampe, les bâtiments et les vides changent à chaque voyage.

Les huit quartiers regroupent **32 postes de travail**. Dans chaque quartier, l’enseigne **PIÈCES** et le petit cercle lumineux signalent le **Comptoir Est**. Approchez-vous et appuyez sur **E** pour acheter vos pièces. Le comptoir partage le stock et les tarifs de la concession du quai. Les autres postes montrent les opérateurs au travail.

## Les quartiers

| Escale | Niveau par rapport au quai | Itinéraire et activité locale |
|---|---:|---|
| Meridian | +2,4 m | Depuis les hauts-fourneaux, passer entre les deux fosses de coulée. Les cheminées et les cheminements surélevés longent les bains de métal. |
| Vermillon | +1,3 m | Traverser le marché de plein air entre les cinq auvents rayés. Les opérateurs y trient des cellules dans les étals du champ solaire. |
| Khepri | −1,7 m | Descendre dans la carrière. Le front de glace oblige à contourner les foreuses et à rejoindre la trouée entre deux excavations. |
| Morrigan | +3,8 m | Traverser la galerie des antennes, puis contourner le puits central par la gauche ou la droite. Une baie vitrée donne sur l’anneau orbital et la planète. |
| Elysia | +4,2 m | Quitter la serre par la passerelle centrale de six mètres de large, suspendue entre deux ouvertures. Les opérateurs travaillent sous les feuillages de part et d’autre du balcon. |
| Stratos | +3,1 m | Entre les relais, suivre la chicane dessinée par les trois trémies en décalage. Les toits ouvrent sur les tours lumineuses. |
| Néréide | −3,3 m | Suivre la galerie de l’écluse entre les réservoirs. Les baies donnent sur l’eau, les algues et les bancs de poissons. |
| Caldeira IX | −4,2 m | Passer entre les presses de la fonderie souterraine. Le corridor tourne entre les deux coulées au-dessus de la lave. |

## Observer les machines

La caméra s’incline à l’approche du cercle. Sur l’anneau d’essai, Rook roule en Bipède lourd, Iris en Aéroglisseur et Mara en Pod vectoriel. Leur indicatif apparaît à proximité. Les trois machines utilisent des couloirs et des allures différents. Mara engage une poussée sur le passage devant la tribune. En **Mouvements réduits**, les trois châssis sont présentés côte à côte.

L’anneau sert aux essais locaux. Les passages observés n’ont aucun effet sur le classement, le profil ou le chronomètre. L’interaction au belvédère redonne accès au dossier du circuit de cette escale.

## Vérification

Le [test des quartiers](../godot/tests/dock_district_test.gd) contrôle les 192 trajets reliant dans les deux sens les douze points historiques aux huit belvédères. Il vérifie l’accès aux 32 postes et aux huit commerces, la continuité de la pente, les vides protégés, l’altitude du pilote, le cadrage d’une machine et la veille des rivaux au retour au hangar.

La [géométrie des quartiers](../godot/scripts/world/dock_district.gd) utilise les mêmes ouvertures pour le sol, les garde-corps et la navigation. Les [ateliers](../godot/scripts/world/dock_sites.gd) sont assemblés par groupes pour permettre de masquer un bâtiment passant entre le pilote et la caméra. Sur l’[anneau](../godot/scripts/world/dock_trials.gd), les châssis sont assemblés un par un en approchant de la terrasse.
