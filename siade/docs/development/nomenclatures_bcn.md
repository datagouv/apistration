# Nomenclatures BCN

La Base centrale des nomenclatures (BCN) du ministère de l'Éducation
nationale publie ses tables (diplômes SISE, MEFSTAT11…) dans le dossier
« BCN - Nomenclatures » de fichiers.numerique.gouv.fr. Certains
fournisseurs n'envoient qu'un code de ces tables : siade en garde une
copie réduite au code et au libellé, versionnée dans le dépôt, pour
exposer le libellé.

- Registre : `config/data/bcn/tables.yml` (id du dossier source, et pour
  chaque table sa colonne de code et ses colonnes de libellé).
- Données : `config/data/bcn/<table>.csv`, colonnes `code,libelle`,
  triées par code, produites par l'importeur : ne pas les éditer à la
  main.
- Lecture : `BCN::Nomenclature.new(:n_diplome_sise).libelle('2300013')`
  renvoie le libellé, ou `nil` pour un code inconnu. La table est chargée
  au premier appel, une fois par process. Une table absente du registre
  lève `BCN::Table::Unknown`.

Le choix de la table d'après le code (longueur, préfixe…) relève du
fournisseur et vit dans son `BuildResource`, pas ici.

## Ajouter une table

1. Ajouter l'entrée au registre, du nom du fichier du dossier sans
   `.csv` (la table BCN en minuscules) :

   ```yaml
   n_diplome_sise:
     code: diplome_sise
     libelle:
       - libelle_intitule_1
       - libelle_intitule_2
   ```

   Plusieurs colonnes de libellé sont jointes par « - », les vides
   ignorées.

2. Lancer `bin/import_bcn <table>` depuis `siade/`, et committer le
   registre et le CSV produit.

## Mettre à jour les tables

Avant chaque rentrée universitaire, et quand un fournisseur envoie des
codes inconnus : `bin/import_bcn <table>` pour chaque table du registre,
une PR par mise à jour, le rapport de l'importeur dans sa description.
Pas de mise à jour automatique : un humain relit chaque changement de
libellé servi.

`bin/import_bcn <table> export.csv` importe un export déjà téléchargé,
tel quel.

L'importeur :

- détecte le séparateur (`,` ou `;`) sur l'en-tête et retire le BOM ;
- réduit les espaces multiples du libellé sans toucher à la casse, pour
  ne pas casser les sigles ;
- garde les codes fermés : un fournisseur peut encore les envoyer ;
- fusionne les lignes d'un même code qui donnent le même libellé.

Il refuse, sans rien écrire :

- un export auquel manque une colonne du registre, ou qui en répète
  une ;
- un enregistrement qui n'a pas autant de champs que l'en-tête, un code
  vide ou un libellé vide ;
- un code présent avec des libellés différents, sauf s'il est listé dans
  `ambiguous_codes` de sa table : il est alors omis du fichier (le
  lecteur renvoie `nil`) et signalé au rapport ;
- un export qui perd plus de 5 % des codes du fichier committé
  (export tronqué).

## Relire le rapport

```text
n_diplome_sise: 50614 codes, 50614 before (+0 -0 ~1)
~ 4100424 HISTOIRE - ;126 => HISTOIRE
```

La première ligne donne les volumes, puis une ligne par code : `+`
ajouté, `-` retiré, `~` libellé changé (ancien `=>` nouveau), `!` omis
car ambigu. Un premier import ne liste pas les codes ajoutés, seulement les omis. À relire
surtout : les codes retirés (un fournisseur qui les envoie encore n'aura
plus de libellé) et les libellés qui changent de sens.
