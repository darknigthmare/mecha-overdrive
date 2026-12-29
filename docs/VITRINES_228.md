# Vitrines et comptoirs des huit ports · 2.28

Dans le hangar à pied, ouvrez le **Plan**, sélectionnez **Ville** et franchissez la porte. Dans le quartier, utilisez le plan pour rejoindre **Arcade**. Les écrans des quatre bornes montrent un slalom miniature. Approchez du cercle devant l’accueil pour lancer le simulateur.

Pour découvrir le marché, passez d’abord devant son rideau de jour. Allez à **Hôtel**, choisissez **Attendre la nuit**, puis revenez. Le rideau laisse voir les étals éclairés et deux propulseurs tournent sur leurs bancs. Le vendeur propose toujours le transfert des épaves vers la casse.

## Huit repères à reconnaître

Chaque quartier conserve ses toits caractéristiques et sa propre disposition des commerces. Un pictogramme à gauche du nom et un présentoir indiquent la fonction des huit adresses.

| Lieu | Enseigne | Derrière le comptoir |
| --- | --- | --- |
| Cantine | Cloche de service | Six marmites de cuivre avec colliers chauffants et jauges lumineuses |
| Hôtel | Clé | Deux horloges animées entourées de casiers à clés |
| Marché de nuit | Croissant de lune | Propulseurs à neuf pales, outillage en caisse et rideau diurne |
| Arcade | Manette | Bornes de slalom, leviers et boutons |
| Résidences | Maison | Douze boîtes à colis avec fentes et voyants |
| Sponsors | Coupe | Trophées à poignées mobiles sur socles métalliques |
| Presse | Appareil photo | Caméras sur supports pivotants avec voyants rouges |
| Supporters | Fanion | Écharpes rayées suspendues à deux tringles |

## Rendu et contrôles

La structure, les présentoirs et le toit partagent un maillage. Les pièces animées et les bandeaux utilisent le second maillage de l’enseigne. Les noms, les habitants et le rideau du marché restent indépendants. L’éclairage des vitrines vient des matériaux et ne requiert aucune lampe supplémentaire. Les trois niveaux de qualité conservent les repères. Le mode Éco et les animations réduites figent les pièces et les affichages. En relecture, les mouvements reprennent le temps du film.

Le test [shopfront_test.gd](../godot/tests/shopfront_test.gd) parcourt les 64 adresses. Il vérifie l’accès aux comptoirs, les deux surfaces, les catégories de pièces, l’occultation derrière une vitrine, le changement d’heure et le retour en arrière. Le test [dock_town_test.gd](../godot/tests/dock_town_test.gd) couvre les 880 trajets à pied et les interactions du quartier.
