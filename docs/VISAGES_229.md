# Les pilotes de la Ligue · 2.29

Dans l’atelier, choisissez la tenue du pilote et placez la caméra aux trois quarts. Tournez ensuite autour du personnage. Le casque radio, la coiffure et les traits du visage font partie du volume. Les mêmes traits se retrouvent derrière la verrière des sept familles de véhicules pilotés.

| Pilote | Traits à reconnaître |
|---|---|
| Sol · Terre | Cheveux sombres rejetés en arrière, barbe courte et iris ambrés |
| Lou · Terre | Mâchoire plus fine, iris verts, chignon auburn et mèches aux tempes |
| Taal · Veyri | Trois nageoires effilées de chaque côté du crâne |
| Rhun · Korr | Arcades marquées, deux cornes recourbées et canines saillantes |
| Ina · Orris | Œil frontal et lobes sensoriels repliés vers la nuque |
| Yû · Sélène | Antennes courbes et iris turquoise |

## Du portrait au cockpit

La [géométrie du visage](../godot/scripts/visual/pilot_portrait.gd) suit trente sections horizontales du menton à la voûte crânienne. Les points sont plus rapprochés autour du nez, des pommettes et des orbites. Les normales suivent le relief. Les mèches et les appendices suivent des courbes et s’affinent aux extrémités. Chaque portrait est construit une fois par modèle et par niveau de détail.

Le [matériau](../godot/scripts/visual/pilot_portrait.gdshader) dessine l’iris, les reflets et les paupières sur la même surface bombée. Les mouvements réduits suspendent les clignements, les changements de regard et les mouvements de mâchoire. Les microdétails de peau et de cheveux s’estompent à distance. Le changement de niveau de détail en ville emploie le même masque que la combinaison.

Dans le cockpit, quinze sections du crâne suffisent. Le même maillage inclut alors les épaules, les sangles et les commandes. Les trois familles télécommandées conservent leurs capteurs. Le nombre de pilotes, l’équipement et les sauvegardes restent inchangés.

## Contrôle local

Le [test des visages](../godot/tests/faces_test.gd) contrôle les douze modèles, le masque des yeux, les proportions, les normales, le partage des maillages et les matériaux individuels. Le [test de présence](../godot/tests/pilot_presence_test.gd) vérifie le passage à la première personne, les budgets des véhicules et le mouvement réduit.
