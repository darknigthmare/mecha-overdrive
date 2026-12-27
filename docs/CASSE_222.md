# Restaurer les huit machines de série

Depuis **Hangar à pied**, ouvrez le **Plan** puis **Épaves**. Vous pouvez aussi vous rendre à la casse, au marché de nuit en ville ou au chantier dans la soute. L’inspection et l’achat exigent votre présence sur la planète de l’épave. Une fois la machine à bord, vous pouvez poursuivre le chantier depuis une autre escale.

## Premier chantier à Meridian

1. Inspectez la **Raptor 09** de Meridian. L’examen est gratuit. Achetez l’épave pour **280 CR**.
2. Déposez le cadre. Il est irrécupérable sur cette machine. Sa remise en place coûte 74 CR si vous ne possédez aucun cadre.
3. Déposez et remontez les deux propulseurs. La dépose alimente le stock et le remontage utilise d’abord les pièces en soute. Les deux opérations sont donc gratuites sur la Raptor.
4. Remplacez le blindage pour 83 CR. Récupérez puis remontez le cœur de série. Avec un stock vide au début, le chantier complet vous revient à **437 CR**, achat compris.
5. Avec cinq postes remontés, choisissez entre la collection, le départ en course et la vente. Une machine de collection peut aussi être exposée dans la soute.

Le stock est partagé entre les huit séries. Pour un poste vide sans pièce disponible, la fourniture coûte 74 CR pour le cadre, 95 CR par propulseur, 83 CR pour le blindage et 145 CR pour le cœur de série. La commande échoue si le solde ne couvre pas le prix.

## Prix et réglages

Le total suppose un stock initial vide. Le réglage ajoute six points à la première caractéristique et en retire trois à la seconde, avant application des limites physiques du châssis.

| Escale | Machine | Achat | Total | Vente | +6 | −3 |
|---|---|---:|---:|---:|---|---|
| Meridian | Raptor 09 · Coulée | 280 | 437 | 1 130 | Maniabilité | Pointe |
| Vermillon | Fenrir · Sirocco | 340 | 435 | 1 190 | Stabilité | Relance |
| Khepri | Mantis · Givre | 400 | 640 | 1 250 | Refroidissement | Blindage |
| Morrigan | Valkyr · Éclipse | 510 | 667 | 1 360 | Pointe | Maniabilité |
| Elysia | Wraith · Sylve | 550 | 645 | 1 400 | Maniabilité | Blindage |
| Stratos | Orbe · Dynamo | 580 | 820 | 1 430 | Relance | Stabilité |
| Néréide | Kraken · Abysse | 610 | 767 | 1 460 | Blindage | Pointe |
| Caldeira IX | Lance · Basalte | 740 | 835 | 1 590 | Pointe | Refroidissement |

**Chaque épave possède un numéro de série unique dans la sauvegarde.** Démanteler un chantier rend les pièces déjà remontées et les pièces encore récupérables. Les éléments déjà déposés restent comptés une seule fois. La vente d’une restauration complète verse le prix d’achat majoré de 850 CR. Ces deux choix retirent définitivement la série de la collection et empêchent de la racheter.

## Avant de courir

Choisissez **Piloter cette série** puis ouvrez une **course rapide** avec le châssis correspondant. Vérifiez la livrée et le numéro de série. Le changement s’applique à votre pilote et conserve la peinture habituelle pour le retour au montage de série. La course rapide distingue les records de la restauration de ceux du châssis courant. Le contre-la-montre homologué conserve le réglage de série.

## Vérification

Depuis le répertoire du projet Godot, lancez `godot --headless --path . --script res://tests/salvage_test.gd`. Le test compare les huit machines au montage de série dans le contrôleur de course. Il vérifie les quarante postes, le réemploi des pièces, les ventes, les profils incomplets et la reprise sur disque. Un essai avec un chemin temporaire volontairement inaccessible vérifie que le solde et l’épave sont restaurés ensemble en cas d’échec de sauvegarde.
