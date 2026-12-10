# Inclusion financière | Prédire la détention d’un compte Mobile Money

Dans le cadre de mon Master 2 en économie appliquée à l’Université Paris Cité, j’ai comparé cinq modèles de classification sous R. Un modèle entraîné dans un pays permet-il aussi d’identifier les titulaires d’un compte Mobile Money dans un autre pays ?

**Projet individuel de Mehdi Aït-Mesbah** · 3 000 personnes · 9 variables explicatives · 2 pays

## Résultat principal

La régression logistique classe correctement **71,3 %** des personnes du test du pays A. Appliquée sans ajustement au pays B, elle tombe à **51,1 %**. Dans ce second pays, prédire systématiquement « sans compte » donnerait déjà 66,7 % de bonnes réponses.

![Taux de bonnes prédictions et AUC-ROC des cinq modèles dans les pays A et B](resultats/comparaison.png)

[Script R](scripts/analysis.R) · [Résultats et matrices de confusion](resultats/performances.csv) · [Graphique PDF](resultats/comparaison.pdf) · [Données et variables](data/README.md)

## Que se passe-t-il dans le pays B ?

Sur 1 000 personnes, le Logit identifie **315 des 333 titulaires** de compte. Il attribue aussi un compte à **471 personnes qui n’en ont pas**. Ainsi, seulement 40,1 % des personnes classées positives détiennent effectivement un compte.

| Modèle | Accuracy A | Accuracy B | AUC-ROC A | AUC-ROC B | F1 B |
|---|---:|---:|---:|---:|---:|
| Régression logistique | 71,3 % | 51,1 % | 0,785 | 0,712 | 0,563 |
| Arbre CART | 69,3 % | 54,2 % | 0,733 | 0,686 | 0,576 |
| Bagging | 66,5 % | 51,7 % | 0,713 | 0,676 | 0,536 |
| Random Forest | 70,2 % | 51,1 % | 0,767 | 0,718 | 0,553 |
| AdaBoost | 71,0 % | 49,8 % | 0,770 | 0,680 | 0,538 |

La forêt aléatoire obtient la meilleure AUC-ROC observée dans le pays B (0,718). Elle conserve donc une capacité à classer les profils, même si son seuil de décision donne beaucoup de faux positifs. Les faibles écarts entre modèles ne suffisent pas à établir une supériorité statistique.

**Recommandation.** Avant d’utiliser ces modèles dans le pays B, je vérifierais la calibration sur un nouvel échantillon local et choisirais un seuil selon le coût des erreurs. Un autre échantillon indépendant permettrait ensuite d’évaluer ce choix.

## Méthode

1. **Cible.** La variable binaire `account_mob` indique si la personne possède un compte Mobile Money au moment de l’enquête. Il s’agit d’une classification du statut observé. L’enquête ne suit pas les ouvertures futures.
2. **Partition stratifiée.** Sur les 2 000 personnes du pays A, 1 400 servent à l’apprentissage et 600 au test interne. Les 1 000 personnes du pays B servent au test externe. Les modèles restent identiques pour les deux tests.
3. **Préparation.** Les huit niveaux d’études manquants sont remplacés par la modalité la plus fréquente dans l’apprentissage. Les neuf variables conservent leur codage numérique, ce qui impose notamment un effet linéaire des codes ordinaux sur le logit.
4. **Apprentissage.** Logit, CART élagué par validation croisée à 10 plis, Bagging (100 arbres), Random Forest (500 arbres, 3 variables candidates par division) et AdaBoost discret (jusqu’à 500 arbres de profondeur 2).
5. **Évaluation.** Le seuil est fixé à 0,5 pour les probabilités et proportions de votes, et à zéro pour la marge AdaBoost. La classe positive correspond à la détention d’un compte. Les métriques sont calculées sans pondération d’enquête.

La part de titulaires passe de 57,5 % dans le test A à 33,3 % dans le test B. Cette différence peut contribuer à la baisse de précision. Les données seules ne permettent pas d’en isoler la cause ni de généraliser les résultats à tous les pays.

## Reproduire l’analyse

Suivre les [instructions sur les données](data/README.md), puis ouvrir R dans le dossier contenant ce README.

```r
install.packages(c("rpart", "randomForest", "haven"))
source("scripts/analysis.R")
```

Le script régénère les fichiers de [résultats](resultats/), dont les [effectifs](resultats/echantillons.csv), le [tableau d’élagage](resultats/elagage.csv) et les [versions utilisées](resultats/session.txt).

Cette réanalyse reprend la question du rapport universitaire avec une partition stratifiée, une imputation commune, un Bagging par forêt à neuf variables candidates et une implémentation explicite d’AdaBoost. Ces choix expliquent pourquoi les scores peuvent différer de ceux du rapport initial.
