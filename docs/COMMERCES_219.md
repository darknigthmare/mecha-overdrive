# Hangar 08 · Du comptoir au banc de remise en état

**Depuis la 2.21.0** · [Quartiers](QUARTIERS_221.md) · [32 tracés](TRACES_221.md) · [Écurie](ECURIE_221.md) · [Essais, rivalités et débrief](PADDOCK_221.md)

Dans le hangar, le pilote peut comparer deux façons de préparer son mécha. Le comptoir propose immédiatement les pièces neuves adaptées au châssis actif. La casse expose seulement deux références récupérées, chacune avec un capteur à recentrer. Le garage classique reste accessible pour ajuster tout le montage.

En 2.20.0, les [commerçants locaux](ESCALES_220.md) appliquent leurs prix au neuf. À la casse, deux [livreurs](VIE_QUAIS_220.md) apportent les références en vente.

## Essayer les deux circuits d’achat

1. À Meridian, choisissez le Bipède lourd dans l’atelier. Au comptoir, repérez le Relais Tactique à **1 650 CR**. Comparez ses indices à ceux du noyau installé. Le signe indique ce que la pose ferait gagner ou perdre. Annulez avant paiement.
2. Sur un profil neuf, allez à la casse. Le même relais coûte **1 155 CR**. La remise de 495 CR rémunère le travail de remise en état. Ouvrez **Inspecter la pièce** et regardez le décalage. À −2, avancez le capteur de deux crans. À +1, reculez-le d’un cran. Le repère doit revenir au centre.
3. Choisissez **Acheter**. La confirmation indique le solde restant. Avec les 1 800 CR de départ, il restera **645 CR**. Annuler conserve le réglage tant que vous examinez cette pièce. Changer de pièce ou quitter le stand interrompt l’inspection.
4. Confirmez le paiement. Le relais rejoint le stock commun sans toucher aux plans ni au noyau installé. Choisissez **Monter** pour le poser gratuitement, ou revenez plus tard à l’atelier. Le noyau déposé reste disponible.

## Règles des stands

| Décision | Conséquence |
|---|---|
| Choisir un châssis | Les deux vendeurs filtrent les neuf références supplémentaires selon la division du châssis. Les neuf modules fournis au départ restent disponibles dans l’atelier. |
| Comparer une pièce | La fiche compare les indices des modules d’un même emplacement. Ces écarts ne prédisent ni la vitesse finale ni un temps au tour. |
| Vérifier le règlement | La classe Série conserve le montage imposé. Préparé admet le niveau 1 et Prototype admet aussi le niveau 2, sous réserve de puissance disponible. |
| Choisir la casse | L’inspection est gratuite. Le recentrage débloque une remise de 30 %. La pièce remise en état conserve toutes les performances du modèle neuf. |
| Gagner des crédits | La sélection de deux références évolue par paliers de 500 CR de gains cumulés. Dépenser, rouvrir le comptoir ou recharger la sauvegarde ne change pas l’arrivage. Plusieurs paliers peuvent être franchis entre deux visites. |
| Revenir avec une pièce achetée | Une référence possédée peut occuper un emplacement de l’arrivage. Le vendeur propose sa pose sans second débit. Le stock est commun à toutes les machines compatibles. |

À la manette ou au clavier, les directions changent la commande sélectionnée. Le retour annule la confirmation en cours, puis ferme le stand. Un bouton de retour est également disponible à l’écran.

## Contrôle de la transaction

Le [service de sauvegarde](../godot/scripts/systems/save_system.gd) recalcule la sélection et le prix au paiement. Il vérifie le châssis actif, la référence, la correction, le solde et la propriété. L’achat enregistre ensemble le crédit et l’inventaire. En cas d’échec d’écriture, le service restaure ces deux valeurs avant de signaler l’erreur. Le montage facultatif constitue une opération séparée. Si cette seconde écriture échoue, la pièce achetée reste dans le stock.

Le [panneau des vendeurs](../godot/scripts/ui/dock_shop.gd) affiche les mêmes données que l’atelier. Le [test des commerces](../godot/tests/dock_shop_test.gd) contrôle les dix châssis, les changements d’arrivage, le paiement, l’annulation, les refus, la reprise après une panne d’écriture, le montage et la lecture du profil sauvegardé.
