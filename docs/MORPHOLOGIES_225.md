# Appuis et trajectoires des dix familles

## Premier essai à la Fonderie

Choisissez **Course rapide → Fonderie Néon → Bipède lourd**, avec les jambes d’origine. Accélérez jusqu’à dépasser 43 % de la vitesse nominale. À l’approche d’un débris, enclenchez le boost environ un quart de seconde avant le contact. À 180 km/h, visez une douzaine de mètres. Le bipède replie ses jambes, passe au-dessus de la pièce et amortit la réception. Le même bouton fonctionne au clavier, à la manette et sur écran tactile.

Le saut exige au moins 8 % d’énergie et consomme 4,5 points en plus de la poussée. Relâchez le boost avant le prochain appel. Le mécanisme se réarme après 1,25 seconde. Un brouillage bloque l’impulsion. L’envol dure environ 0,49 seconde pour une hauteur maximale de 73 cm. Quand les pieds dépassent 34 cm, ils évitent les mines et les débris détachés. Le braquage est réduit en l’air. Une passerelle brisée, un autre mécha et un portail restent des obstacles.

## Choisir une ligne

En Ligue, prendre la corde réduit le chemin parcouru pour un même angle et augmente la force qui déporte la machine vers l’extérieur. L’écart de longueur est plafonné à 7 % dans les épingles. Mieux vaut parfois élargir l’entrée et accélérer à la sortie. Les adversaires choisissent leur ligne en fonction du châssis avant de tenir compte des dangers, des bifurcations et des autres pilotes.

| Machine | À essayer en piste | Effet attendu |
|---|---|---|
| Bipède lourd | Déclencher le boost sur jambes à l’approche d’une pièce détachée | Saut court, repli des pieds puis compression à la réception. |
| Tripode | Stabiliser la direction pendant quatre dixièmes de seconde | Le troisième appui limite la dérive. Un braquage franc ou le dérapage libère l’ancrage. |
| Quadrupède | Freiner avant un virage en dévers puis relancer à la corde | Les pattes avant prennent de la charge, la machine glisse moins et récupère plus vite à la réception. |
| Hexapode | Négocier le virage sur terre meuble | L’alternance des deux groupes de trois pattes améliore la réponse et réduit la résistance du terrain. |
| Octopode | Garder le cap parmi les débris, anticiper le prochain changement de file | Les appuis répartissent le choc. Le cadre lourd change plus lentement de direction. |
| Aéroglisseur | Laisser filer une dérive, puis freiner | Le coussin conserve l’angle de glisse à haute vitesse. Le frein réaligne la poussée. |
| Pod vectoriel | Lever les gaz avant l’épingle et réaccélérer une fois en ligne | La tension des nacelles diminue quand on coupe les gaz, ce qui facilite la mise en virage. |
| Monoroue | Tenir une inclinaison puis enchaîner un virage opposé | L’angle pris réduit les pertes à la corde. Le transfert d’un côté à l’autre prend du temps. |
| Rouleur | Lâcher la direction après un appui puis recommencer en freinant | La sphère conserve son élan transversal, que le frein raccourcit. |
| Land Speeder | Comparer un virage plat rapide avec une crête | La caisse s’abaisse à grande vitesse. L’effet de sol s’atténue lorsque la pente bascule. |

**Les chenilles segmentées** se montent sur chacune des dix familles. Elles atténuent les chocs contre les débris, mordent dans le sol meuble et dissipent davantage d’énergie en virage. Une conversion sur un bipède remplace les jambes et leur saut. Le Pod vectoriel conserve ses deux nacelles de série. Son ancien identifiant interne `tracked` reste compatible avec les profils sauvegardés.

## Six territoires ouverts

Sur Kharis, Nacre, Vesper, Silex, Orée et Ione, le modèle lit la surface réellement empruntée, y compris les voies hautes. La pente influe sur la reprise et la décélération. L’adhérence et l’inertie gouvernent l’écart entre le cap visé et le sens du déplacement. Pour faire demi-tour après une livraison, levez les gaz et braquez à fond. Le pivot est renforcé à moins de 19 m/s et revient progressivement au réglage de course à 31 m/s. À l’arrêt, le véhicule ne recule pas seul.

Les envols en terrain libre utilisent les rampes magnétiques. Les jambes des bipèdes et des quadrupèdes renforcent l’impulsion, les patins en sustentation l’augmentent sous boost. L’énergie, les records et le comptage des anneaux suivent les règles des Terres libres. L’impact de la réception se dissipe sur environ un quart de seconde.

## Validation et limites

Le [test des appuis](../godot/tests/ground_response_test.gd) parcourt les 500 combinaisons de cadre, de locomotion et de montage. Il vérifie les dix réactions, le gain de distance à la corde, le contact avec les débris, les commandes, les six reliefs et les films. Les objectifs de portée sont contrôlés séparément sur [360 sauts](../godot/tests/frontier_flight_test.gd). Le contrôle des [180 livraisons](../godot/tests/frontier_mail_test.gd) évalue notamment le demi-tour à la prise en charge des œufs de corail à Nacre.

Le calcul conserve la simulation à pas fixe du jeu. Les appuis modulent les efforts et l’animation du châssis. La collision entre méchas repose sur le volume orienté de la machine entière. L’option de réduction des mouvements atténue les animations secondaires et préserve le déplacement physique.

Les films sur circuit conservent la hauteur du saut par pas de 2,5 cm, sans allonger l’enregistrement. Les anciens films des tracés v1 à v3 restent au sol. Après rechargement, les réglages fins de roulis et de suspension ne sont pas enregistrés individuellement. Les films de terrain libre conservent leurs données de vol spécifiques.
