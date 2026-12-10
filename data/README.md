# Données de l’enquête

Source indiquée dans le matériel pédagogique fourni en Master 2 — Banque mondiale, [The Global Findex Database 2025](https://microdata.worldbank.org/index.php/catalog/7860), collecte 2024, référence WLD_2024_FINDEX_v01_M. Les extraits pédagogiques désignent les pays par A et B. Le fichier mondial seul ne permet pas de reconstituer à l’identique ces deux échantillons.

Pour reproduire les scores avec les extraits du cours, copier dans ce dossier les fichiers suivants.

| Fichier Stata | Échantillon | Effectif |
|---|---|---:|
| Sample_1_Groupe_1.dta | Pays A | 2 000 |
| Sample_2.dta | Pays B | 1 000 |

Le script lit aussi les colonnes numériques brutes des deux extraits au format CSV, sous les noms A.csv et B.csv (séparateur virgule, première ligne avec les noms de colonnes). Ces fichiers ont priorité sur les fichiers Stata. La réanalyse a utilisé ces CSV. Les données individuelles ne sont pas incluses dans le dépôt.

| Variable | Information |
|---|---|
| account_mob | Compte Mobile Money (1 pour oui, 0 pour non) |
| age | Âge |
| female | Sexe déclaré |
| educ | Niveau d’études |
| inc_q | Quintile de revenu |
| emp_in | Participation au marché du travail |
| con1 | Possession d’un téléphone mobile |
| urbanicity | Zone de résidence |
| account_fin | Compte auprès d’une institution financière |
| internet_use | Utilisation d’Internet |
