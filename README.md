# olap-sales-ssas-cube

Mini-projet OLAP : conception et exploitation d'un système d'analyse des ventes à partir d'un Data Warehouse relationnel, avec **SQL Server Analysis Services (SSAS)** en modes **Tabular (DAX)** et **Multidimensional (MDX)**.

> Ce dépôt documente principalement la \*\*Partie B\*\* (cube multidimensionnel `Cube\_Ventes`). Les parties A (Tabular / DAX), C (requêtes MDX) et D (comparaison) sont prévues dans la structure du dépôt.

\---

## Sommaire

1. [Contexte](#1-contexte)
2. [Architecture](#2-architecture)
3. [Modèle de données](#3-modèle-de-données)
4. [Structure du dépôt](#4-structure-du-dépôt)
5. [Prérequis et installation](#5-prérequis-et-installation)
6. [Cloner et ouvrir le projet](#6-cloner-et-ouvrir-le-projet)
7. [Charger le Data Warehouse](#7-charger-le-data-warehouse)
8. [Déployer et traiter le cube](#8-déployer-et-traiter-le-cube)
9. [Visualiser avec Power BI](#9-visualiser-avec-power-bi)
10. [Problèmes connus et solutions](#10-problèmes-connus-et-solutions)
11. [Livrables](#11-livrables)

\---

## 1\. Contexte

Une entreprise commerciale souhaite analyser ses ventes selon quatre axes :

* les **produits**
* les **clients**
* les **magasins**
* le **temps**

Les données sont stockées dans un Data Warehouse relationnel (schéma en étoile). Deux modèles analytiques sont construits à partir de ces mêmes données :

|Modèle|Technologie|Langage|Partie|
|-|-|-|-|
|Tabulaire|SSAS Tabular|DAX|A|
|Multidimensionnel (cube OLAP)|SSAS Multidimensional|MDX|B et C|

\---

## 2\. Architecture

```
┌──────────────────────┐      ┌──────────────────────────────┐
│  Fichiers CSV        │      │  SQL Server (moteur)         │
│  (5 tables)          │ ───► │  Base : DW\_Ventes            │
└──────────────────────┘      │  Schéma en étoile            │
                              └──────────────┬───────────────┘
                                             │ OLE DB
                                             ▼
                              ┌──────────────────────────────┐
                              │  Projet SSAS Multidimensional│
                              │  (Visual Studio)             │
                              │  Data Source → DSV           │
                              │  → Dimensions → Cube         │
                              └──────────────┬───────────────┘
                                             │ Déploiement
                                             ▼
                              ┌──────────────────────────────┐
                              │  Instance SSAS               │
                              │  localhost\\MULTIDIM2         │
                              │  Base : CubeVentes\_DB        │
                              │  Cube : Cube\_Ventes          │
                              └──────────────┬───────────────┘
                                             │ Connexion dynamique
                                             ▼
                              ┌──────────────────────────────┐
                              │  Power BI Desktop / SSMS /   │
                              │  Excel (requêtes MDX)        │
                              └──────────────────────────────┘
```

### Composants du projet SSAS (`multidimensional/`)

|Élément|Nom|
|-|-|
|Projet|`PartieB`|
|Source de données|`DESKTOP-T07F87G.ds` (OLE DB vers `DW\_Ventes`)|
|Data Source View|`DSV\_Ventes.dsv`|
|Cube|`Cube\_Ventes`|
|Base SSAS déployée|`CubeVentes\_DB`|

### Dimensions et hiérarchies

|Dimension|Table source|Hiérarchie|
|-|-|-|
|Date\_Dim (Temps)|`date\_dim`|`Année → Trimestre → Mois`|
|Products\_Dim (Produit)|`products\_dim`|`Catégorie → Produit`|
|Store\_Dim (Magasin)|`store\_dim`|`Région → Ville → Magasin`|
|Customers\_Dim (Client)|`customers\_dim`|aucune|

### Mesures

|Mesure|Colonne source|Agrégation|
|-|-|-|
|CA Total|`total\_amount`|Sum|
|Quantité totale|`quantity`|Sum|
|Nombre de ventes|`sale\_id`|DistinctCount|

\---

## 3\. Modèle de données

Schéma en étoile : une table de faits au centre, quatre dimensions autour.

```
              store\_dim
                  ▲
                  │ store\_id
 date\_dim ◄── sales\_fact ──► products\_dim
   date\_id        │ product\_id
                  │ customer\_id
                  ▼
             customers\_dim
```

|Table|Colonnes|
|-|-|
|`sales\_fact`|`sale\_id`, `product\_id`, `customer\_id`, `date\_id`, `store\_id`, `quantity`, `unit\_price`, `total\_amount`|
|`products\_dim`|`product\_id`, `product\_name`, `category`, `brand`|
|`customers\_dim`|`customer\_id`, `name`, `gender`, `age`|
|`date\_dim`|`date\_id`, `full\_date`, `day`, `month`, `year`, `quarter`|
|`store\_dim`|`store\_id`, `store\_name`, `day`, `city`, `state`|

Remarques :

* `date\_id` est un entier au format `AAAAMMJJ` (ex. `20260616`).
* `date\_dim` contient une ligne par jour (731 lignes), donc les valeurs de `year`, `quarter` et `month` se répètent. C'est la source d'une erreur classique de clés en double (voir [section 10](#10-problèmes-connus-et-solutions)).
* `sales\_fact` contient 5000 lignes.

### Calculs nommés dans la DSV (table `date\_dim`)

Pour obtenir des clés uniques par trimestre et par mois :

|Nom|Expression|
|-|-|
|`quarter\_key`|`CAST(\[year] AS int) \* 10 + CAST(\[quarter] AS int)`|
|`quarter\_label`|`CAST(\[year] AS varchar(4)) + '-T' + CAST(\[quarter] AS varchar(2))`|
|`month\_key`|`CAST(\[year] AS int) \* 100 + CAST(\[month] AS int)`|
|`month\_label`|`CAST(\[year] AS varchar(4)) + '-' + RIGHT('0' + CAST(\[month] AS varchar(2)), 2)`|

Configuration des attributs de `Date\_Dim` :

|Attribut|KeyColumns|NameColumn|
|-|-|-|
|Year|`year`|`year`|
|Quarter|`quarter\_key`|`quarter\_label`|
|Month|`month\_key`|`month\_label`|

\---

## 4\. Structure du dépôt

```
olap-sales-ssas-cube/
├── README.md
├── sales\_fact.csv
├── products\_dim.csv
├── customers\_dim.csv
├── date\_dim.csv
├── store\_dim.csv
├── sql/                   # Scripts de création et de chargement
├── PartieB/               # Projet SSAS Multidimensional (PartieB)

├── visualisation\_partieB  # Projet Power BI pour visualiser les donnes du partie B
├── Capture\_PartieB/       # Captures d'écran des modèles et analyses
└── report/                # Rapport comparatif (2 à 3 pages)
```

\---

## 5\. Prérequis et installation

### Système

* **Windows 10/11** (SSAS n'existe pas sous macOS ni Linux).
* Environ **10 Go** d'espace disque libre et **8 Go de RAM** recommandés.
* Une connexion Internet pour les téléchargements.

### Logiciels

|Logiciel|Rôle|Remarque|
|-|-|-|
|**SQL Server** (Developer)|Moteur de base de données pour `DW\_Ventes`|Gratuit|
|**SQL Server Analysis Services**, mode **Multidimensional**|Héberge le cube|Voir l'avertissement sur l'édition ci-dessous|
|**SSMS** (SQL Server Management Studio)|Administration et requêtes|Installé séparément|
|**Visual Studio** (Community)|Construction du projet SSAS|Charge de travail *Stockage et traitement de données*|
|Extension **Microsoft Analysis Services Projects**|Types de projet SSAS dans Visual Studio|Téléchargement et dépendances de plusieurs centaines de Mo|
|**Power BI Desktop** (facultatif)|Visualisation|Gratuit|

> SQL Server Express n'inclut pas SSAS.

### 5.1 Installer SQL Server et SSAS

1. Lancez le programme d'installation de SQL Server → **Custom**.
2. Choisissez **Nouvelle installation autonome**.
3. Cochez **Database Engine Services** (pour `DW\_Ventes`).
4. Pour SSAS, créez une **instance nommée** (par exemple `MULTIDIM2`) avec le mode **Multidimensional and Data Mining Mode**, et ajoutez votre utilisateur Windows comme administrateur SSAS.

> \*\*Une instance SSAS = un seul mode.\*\* Pour faire la Partie A (Tabular) et la Partie B (Multidimensional), il faut deux instances SSAS distinctes (par exemple `TABULAR` et `MULTIDIM2`).

> \*\*Attention à l'édition.\*\* Avec SQL Server 2025, l'édition \*\*Standard Developer\*\* est refusée par les outils clients (erreur `The current edition 'StandardDeveloper64' ... is not supported by the client`). Installez l'instance SSAS en édition \*\*Evaluation\*\* (180 jours) ou utilisez SQL Server 2022 Developer. Voir la \[section 10](#10-problèmes-connus-et-solutions).

> Si le programme d'installation signale \*\*Restart computer\*\* en échec, redémarrez le PC puis relancez l'installation.

### 5.2 Installer SSMS

SSMS n'est plus inclus dans l'installateur de SQL Server. Installez-le séparément. Pour utiliser Analysis Services dans SSMS 21 ou 22, ajoutez au besoin la charge de travail ou le composant *Analysis Services* via le Visual Studio Installer.

### 5.3 Installer Visual Studio et l'extension SSAS

1. Installez **Visual Studio Community** avec la charge de travail **Stockage et traitement de données**.
2. Dans Visual Studio : **Extensions → Gérer les extensions**, cherchez **Microsoft Analysis Services Projects**, téléchargez-la.
3. **Fermez complètement Visual Studio** pour que l'installateur VSIX termine (cela peut prendre 30 minutes ou plus, car des dépendances sont téléchargées).
4. Rouvrez Visual Studio → **Créer un projet** → cherchez `Analysis Services` : le type **Projet multidimensionnel Analysis Services** doit apparaître.

### 5.4 Vérifier l'installation

* Dans `services.msc`, le service **SQL Server Analysis Services (MULTIDIM2)** doit être *En cours d'exécution*.
* Dans SSMS : **Connecter → Analysis Services…** → serveur `localhost\\MULTIDIM2`. Dans les propriétés du serveur, **Server Mode** doit afficher *Multidimensional*.

\---

## 6\. Cloner et ouvrir le projet

```bash
git clone https://github.com/maha625/olap-sales-ssas-cube.git
cd olap-sales-ssas-cube
```

Puis dans Visual Studio : **Fichier → Ouvrir → Projet/Solution** et sélectionnez le fichier de solution (`.sln`) ou de projet (`.dwproj`) du dossier `multidimensional/`.

### Adapter la configuration à votre machine

Ces trois réglages dépendent de votre PC et doivent être modifiés après le clonage.

1. **Source de données** (`DESKTOP-T07F87G.ds`) : double-cliquez, **Edit…**, puis renseignez votre nom de serveur SQL, l'authentification Windows et la base `DW\_Ventes`. Pilote recommandé : *Microsoft OLE DB Driver for SQL Server*. En cas d'erreur de certificat, ajoutez `Trust Server Certificate=True` (onglet **Toutes**).
2. **Impersonation** (onglet *Impersonation Information* de la source de données) : choisissez *Use a specific Windows user name and password* avec votre compte Windows, sinon *Use the service account* (à condition que le compte du service SSAS ait accès à `DW\_Ventes`).
3. **Cible de déploiement** : clic droit sur le projet → **Propriétés → Déploiement** :

   * **Serveur** : `localhost\\MULTIDIM2` (ou le nom de votre instance)
   * **Base de données** : `CubeVentes\_DB`

> Ne committez jamais de mot de passe. Le mot de passe d'impersonation n'est pas stocké dans les fichiers du projet.

\---

## 7\. Charger le Data Warehouse

### 7.1 Créer la base

Dans SSMS, connectez-vous au **Moteur de base de données** et créez la base `DW\_Ventes`.

### 7.2 Importer les CSV

> \*\*Piège connu.\*\* L'assistant \*Importer un fichier plat\* de SSMS échoue avec l'erreur « Le format de la chaîne d'entrée est incorrect » lorsque les décimaux utilisent le point (`6379.54`) et que Windows est en français. Utilisez `BULK INSERT`, qui ne dépend pas de la langue.

Les CSV du projet utilisent le séparateur `;`, l'encodage UTF-8 avec BOM et des fins de ligne CRLF. Copiez-les dans un dossier lisible par le service SQL Server (par exemple `C:\\temp\\`).

Exemple pour `sales\_fact` :

```sql
USE DW\_Ventes;
GO

CREATE TABLE sales\_fact (
    sale\_id      INT           NOT NULL PRIMARY KEY,
    product\_id   INT           NOT NULL,
    customer\_id  INT           NOT NULL,
    date\_id      INT           NOT NULL,
    store\_id     INT           NOT NULL,
    quantity     INT           NOT NULL,
    unit\_price   DECIMAL(18,2) NOT NULL,
    total\_amount DECIMAL(18,2) NOT NULL
);
GO

BULK INSERT sales\_fact
FROM 'C:\\temp\\sales\_fact.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0d0a',
    CODEPAGE = '65001'
);
GO

SELECT COUNT(\*) FROM sales\_fact;   -- 5000
```

Procédez de la même façon pour les quatre dimensions (importez-les **avant** `sales\_fact`). Chaque table de dimension doit avoir une **clé primaire** sur son identifiant.

### 7.3 Clés étrangères (recommandé)

```sql
ALTER TABLE sales\_fact ADD CONSTRAINT fk\_product  FOREIGN KEY (product\_id)  REFERENCES products\_dim(product\_id);
ALTER TABLE sales\_fact ADD CONSTRAINT fk\_customer FOREIGN KEY (customer\_id) REFERENCES customers\_dim(customer\_id);
ALTER TABLE sales\_fact ADD CONSTRAINT fk\_date     FOREIGN KEY (date\_id)     REFERENCES date\_dim(date\_id);
ALTER TABLE sales\_fact ADD CONSTRAINT fk\_store    FOREIGN KEY (store\_id)    REFERENCES store\_dim(store\_id);
```

### 7.4 Vérifier le chargement

```sql
SELECT 'sales\_fact' AS t, COUNT(\*) AS n FROM sales\_fact
UNION ALL SELECT 'products\_dim',  COUNT(\*) FROM products\_dim
UNION ALL SELECT 'customers\_dim', COUNT(\*) FROM customers\_dim
UNION ALL SELECT 'date\_dim',      COUNT(\*) FROM date\_dim
UNION ALL SELECT 'store\_dim',     COUNT(\*) FROM store\_dim;
```

Les nombres doivent correspondre aux lignes des CSV.

\---

## 8\. Déployer et traiter le cube

1. Vérifiez la cible de déploiement (section 6).
2. Clic droit sur le projet → **Déployer**.
3. Si une fenêtre de traitement s'ouvre, cliquez sur **Exécuter**. Le statut final doit être **Traitement réussi**.
4. Ouvrez `Cube\_Ventes.cube` → onglet **Navigateur**, glissez **CA Total** dans la zone de données et la hiérarchie `Année-Trimestre-Mois` en lignes.

Si le déploiement échoue sans message clair, traitez les dimensions **une par une** (clic droit sur la dimension → **Traiter → Exécuter**, puis **Afficher les détails…**) pour obtenir la vraie cause, puis traitez le cube.

\---

## 9\. Visualiser avec Power BI

Power BI Desktop → **Obtenir des données → Base de données SQL Server Analysis Services** :

* **Serveur** : `localhost\\MULTIDIM2`
* **Base de données** : `CubeVentes\_DB`
* **Mode** : **Connexion dynamique**

Avec une connexion dynamique à un cube, seuls les champs définis dans SSAS sont disponibles : un attribut absent (par exemple `City`) doit d'abord être ajouté à la dimension dans Visual Studio, puis le cube redéployé. Il n'est pas possible de créer des mesures DAX dans ce mode.

\---

## 10\. Problèmes connus et solutions

|Symptôme|Cause|Solution|
|-|-|-|
|Le type de projet SSAS n'apparaît pas dans Visual Studio|Extension non installée ou installation VSIX non terminée|Installer *Microsoft Analysis Services Projects*, fermer Visual Studio, attendre la fin du VSIX|
|*Analysis Services…* grisé dans SSMS|Composant Analysis Services de SSMS absent|Ajouter le composant via le Visual Studio Installer|
|`Le fournisseur 'SQLNCLI11' n'est pas inscrit`|Native Client 11 obsolète|Utiliser *Microsoft OLE DB Driver for SQL Server*|
|`SSL Provider : la chaîne de certificats a été fournie par une autorité qui n'est pas approuvée`|Chiffrement obligatoire avec certificat auto-signé|Chiffrement facultatif et/ou `Trust Server Certificate=True`|
|`The current edition 'StandardDeveloper64' ... is not supported by the client`|Édition Standard Developer de SQL Server 2025 non reconnue par les bibliothèques clientes|Installer SSAS en édition **Evaluation** (ou SQL Server 2022 Developer)|
|Import CSV : « Le format de la chaîne d'entrée est incorrect »|Décimaux avec point sur un Windows en français|Utiliser `BULK INSERT`|
|`Échec du déploiement` avec une fenêtre de progression vide|Échec avant l'envoi du script (serveur injoignable, édition non supportée)|Vérifier le service SSAS, le nom de l'instance et son édition|
|Le traitement échoue pour plusieurs dimensions à la fois|Annulation en cascade de la transaction|Traiter les dimensions une par une pour isoler la première erreur|
|`Une clé d'attribut en double a été trouvée` sur `Quarter` ou `Month`|`date\_dim` a une ligne par jour : clé non unique, ou nom différent pour une même clé|Clés uniques via les calculs nommés `quarter\_key` et `month\_key` (section 3) ; la clé de `Year` doit être `year` seul|
|Un attribut lit plus de colonnes que prévu dans le journal de traitement|Clé composite résiduelle sur un attribut lié|Ne garder qu'une seule colonne dans `KeyColumns`|
|Triangle jaune sur une hiérarchie|Relations d'attributs absentes ou à l'envers|Relier du niveau le plus fin vers le plus large (`Mois → Trimestre → Année`, `Produit → Catégorie`)|
Les avertissements de bonnes pratiques (relations *Rigid*, hiérarchies d'attributs visibles, absence de dimension de type *Time*, fournisseur OLE DB non pris en charge) ne bloquent pas le déploiement.

\---
## Modèle Tabulaire SSAS (`TabularVentes`) et visualisation Power BI

Le dossier `Projet_TabularVentes/` contient le modèle tabulaire construit avec SQL Server Analysis Services (mode Tabulaire) sur le Data Warehouse relationnel (`VentesDW`) :

- **Tables importées** : `sales_fact` (table de faits), `products_dim`, `customers_dim`, `date_dim` et `store_dim`.
- **Relations** : schéma en étoile reliant `sales_fact` aux tables de dimensions via leurs clés respectives (`product_id`, `customer_id`, `date_id`, `store_id`).
- **Mesures DAX** :
  - `CA Total = SUM(sales_fact[total_amount])`
  - `Nombre Ventes = DISTINCTCOUNT(sales_fact[sale_id])`
  - `Quantite Totale = SUM(sales_fact[quantity])`
- **Visualisation** : le fichier `visualisation_partieB.pbix` exploite le modèle tabulaire pour analyser les ventes (CA par catégorie de produit, par ville, par année et nombre de ventes par magasin).

## Exploitation du cube avec MDX (`MDX/`)

Le dossier `MDX/` regroupe le script `requetes_mdx.mdx` ainsi que les captures d'exécution réalisées sous SSMS sur l'instance multidimensionnelle:

- **Roll-up** : regroupement du chiffre d'affaires total (`[Measures].[CA Total]`) par année (`[Date_Dim].[Year].[Year]`) (`MDX_Roll_up_CA_Total_par_annee_Cube_Ventes.png`).
- **Drill-down** : détail du CA annuel par trimestre (`[Date_Dim].[Quarter].[Quarter]`) puis par mois (`[Date_Dim].[Month].[Month]`) (`Drill_down_CA_annee_trimestre_mois.png`).
- **Slice** : filtrage des ventes sur l'année `2025` via la clause `WHERE` (`Slice_ventes_annee_2025.png`).
- **Dice** : analyse croisée de deux catégories (`Accessoires`, `Informatique`) sur deux villes (`Fes`, `Rabat`) (`Dice_Accessoires_Informatique_Fes_Rabat.png`).
- **CA par catégorie de produit** : affichage du chiffre d'affaires total par catégorie (`CA_par_categorie_de_produit.png`).

## Auteur

Projet réalisé dans le cadre du module *Data Warehouse et Business Intelligence* par:

* Maha EL ALLAM.
* Fatima-Ezzahrae ZIYTER

