# Data Dictionary — Rules Engine MPL (proposition Claude)

> Référence détaillée colonne par colonne du schéma physique généré par CAP.
> Schéma logique : `architecture.md` §5. Vue ERD : `erd.md`.

---

## 0. Conventions

- Toutes les valeurs d'énum sont préfixées `_` (cf. ADR-001).
- Tables matérialisées via CAP : nom = `<NAMESPACE>_<ENTITY>` en
  uppercase snake (ex: `RULES_FACTSOURCES`). Le namespace ici est `rules`.
- Aspect `managed` ⇒ ajoute `createdAt`, `createdBy`, `modifiedAt`, `modifiedBy`.
- Aspect `cuid` ⇒ ajoute `ID VARCHAR(36)` PK auto-généré.
- Les longueurs `String` sans bornes sont à éviter — toutes spécifiées ici.

---

## 1. Énumérations

### `ValueType : String(15)`
| Code | Description |
|---|---|
| `_STRING` | Chaîne de caractères |
| `_INTEGER` | Entier 64 bits |
| `_DECIMAL` | Décimal `(30, 10)` |
| `_BOOLEAN` | Booléen |
| `_DATE` | Date sans heure |
| `_TIME` | Heure sans date |
| `_TIMESTAMP` | Date + heure |

### `EntityStatus : String(10)`
| Code | Description |
|---|---|
| `_DRAFT` | Brouillon, non chargée par le runtime |
| `_ACTIVE` | Active, chargée et évaluée |
| `_INACTIVE` | Désactivée explicitement |

### `NodeType : String(10)`
| Code | Description |
|---|---|
| `_GROUP` | Combinateur logique (`_AND` / `_OR`) avec children |
| `_CONDITION` | Feuille : `factField` + `operator` + `values` |
| `_TRAVERSAL` | Itération sur une collection 1:n + quantifier |

### `Combinator : String(5)`
| Code | Description |
|---|---|
| `_AND` | Tous les children doivent matcher |
| `_OR` | Au moins un child doit matcher |

### `Cardinality : String(5)`
| Code | Description |
|---|---|
| `_ONE` | Source en 1:1 vis-à-vis du parent (accès plat) |
| `_MANY` | Source en 1:n (nécessite TRAVERSAL pour évaluer) |

### `Quantifier : String(5)`
| Code | Description |
|---|---|
| `_ANY` | ∃ : au moins un élément matche le sous-arbre |
| `_ALL` | ∀ : tous les éléments matchent |
| `_NONE` | ¬∃ : aucun élément ne matche |

### `Operator : String(15)`
| Code | Description | Nb `values` attendu |
|---|---|---|
| `_EQ` | Égalité | 1 |
| `_NE` | Différence | 1 |
| `_GT` | Strictement supérieur | 1 |
| `_GTE` | Supérieur ou égal | 1 |
| `_LT` | Strictement inférieur | 1 |
| `_LTE` | Inférieur ou égal | 1 |
| `_CONTAINS` | Sous-chaîne | 1 |
| `_STARTS_WITH` | Préfixe | 1 |
| `_ENDS_WITH` | Suffixe | 1 |
| `_IN` | Dans la liste | ≥ 1 |
| `_NOT_IN` | Hors de la liste | ≥ 1 |
| `_BETWEEN` | Bornes inclusives | 2 (low @ seq 0, high @ seq 1) |
| `_NOT_BETWEEN` | Hors bornes | 2 (idem) |
| `_IS_NULL` | Field NULL ou source absente | 0 |
| `_IS_NOT_NULL` | Field non NULL | 0 |

### `ActionType : String(15)`
| Code | Description |
|---|---|
| `_TAG` | Apposer un tag/label sur le MPL |
| `_NOTIFY` | Notifier un canal externe (Slack, email, Teams) |
| `_FILTER` | Inclure/exclure le MPL d'une vue filtrée |
| `_ENRICH` | Écrire une valeur sur un field cible |

---

## 2. `RULES_FACTSOURCES`

Catalogue déclaratif des entités SAP IS sur lesquelles les règles peuvent porter.

| Colonne                  | Type           | NULL | Clé             | Default | Description                                                                       |
| ------------------------ | -------------- | ---- | --------------- | ------- | --------------------------------------------------------------------------------- |
| `name`                   | VARCHAR(100)   | NON  | PK              | —       | Nom technique SAP IS au pluriel (`MessageProcessingLogs`, `MessageProcessingLogAttachments`) |
| `label`                  | VARCHAR(200)   | OUI  | —               | —       | Libellé front                                                                     |
| `description`            | VARCHAR(500)   | OUI  | —               | —       | Description fonctionnelle                                                         |
| `cardinality`            | VARCHAR(5)     | NON  | —               | —       | `_ONE` ou `_MANY` vis-à-vis du parent                                             |
| `parentSource_name`      | VARCHAR(100)   | OUI  | FK → self       | —       | Source parent ; NULL = racine MPL                                                 |
| `parentKeyField`         | VARCHAR(100)   | OUI  | —               | —       | Nom de la colonne FK sur le parent ; NULL = embedded                              |
| `expandPath`             | VARCHAR(200)   | OUI* | —               | —       | Path CAP relatif à la racine. *NULL uniquement si racine. Convention : `lowerCamelCase`, segments séparés par `.` |
| `sequence`               | INT            | OUI  | —               | 0       | Ordre d'affichage front                                                           |
| `createdAt`              | TIMESTAMP      | OUI  | —               | NOW     | `managed`                                                                         |
| `createdBy`              | VARCHAR(255)   | OUI  | —               | $user   | `managed`                                                                         |
| `modifiedAt`             | TIMESTAMP      | OUI  | —               | NOW     | `managed`                                                                         |
| `modifiedBy`             | VARCHAR(255)   | OUI  | —               | $user   | `managed`                                                                         |

**Indexes** :
- `pk_factsources` (`name`) — primary
- `ix_factsources_parent` (`parentSource_name`)

**CHECK constraints** (DDL post-CAP) :
- Aucune dans cette table (les invariants H14 cycle, H15 cohérence racine sont en handler)

---

## 3. `RULES_FACTFIELDS`

Catalogue des couples `(source, field)` évaluables par les règles.

| Colonne                  | Type           | NULL | Clé             | Default | Description                                                                       |
| ------------------------ | -------------- | ---- | --------------- | ------- | --------------------------------------------------------------------------------- |
| `source_name`            | VARCHAR(100)   | NON  | PK + FK → FactSources.name | —       | Source porteuse du field                                                          |
| `field`                  | VARCHAR(100)   | NON  | PK              | —       | Nom CAP du field (ex: `Status`, `Name`, `LogLevel`)                               |
| `valueType`              | VARCHAR(15)    | NON  | —               | —       | Type de la valeur attendue (cf. enum `ValueType`)                                 |
| `label`                  | VARCHAR(200)   | OUI  | —               | —       | Libellé front                                                                     |
| `description`            | VARCHAR(500)   | OUI  | —               | —       | Description fonctionnelle                                                         |
| `nullable`               | BOOLEAN        | OUI  | —               | TRUE    | Indique si le field source SAP IS peut être NULL                                  |
| `sequence`               | INT            | OUI  | —               | 0       | Ordre d'affichage front                                                           |
| `createdAt`              | TIMESTAMP      | OUI  | —               | NOW     | `managed`                                                                         |
| `createdBy`              | VARCHAR(255)   | OUI  | —               | $user   | `managed`                                                                         |
| `modifiedAt`             | TIMESTAMP      | OUI  | —               | NOW     | `managed`                                                                         |
| `modifiedBy`             | VARCHAR(255)   | OUI  | —               | $user   | `managed`                                                                         |

**Indexes** :
- `pk_factfields` (`source_name`, `field`) — primary composite
- `ix_factfields_source` (`source_name`) — lookup tous les fields d'une source

---

## 4. `RULES_RULES`

Racine d'une règle Easy Rules.

| Colonne                  | Type           | NULL | Clé             | Default     | Description                                                                       |
| ------------------------ | -------------- | ---- | --------------- | ----------- | --------------------------------------------------------------------------------- |
| `ID`                     | VARCHAR(36)    | NON  | PK              | UUID auto   | `cuid`                                                                            |
| `name`                   | VARCHAR(100)   | NON  | UK              | —           | Nom technique unique                                                              |
| `description`            | VARCHAR(500)   | OUI  | —               | —           | Description fonctionnelle                                                         |
| `priority`               | INT            | OUI  | —               | 100         | Easy Rules ASC, **CHECK > 0** (DDL)                                               |
| `status`                 | VARCHAR(10)    | NON  | —               | `'_DRAFT'`  | Cf. `EntityStatus`                                                                |
| `createdAt`              | TIMESTAMP      | OUI  | —               | NOW         | `managed`                                                                         |
| `createdBy`              | VARCHAR(255)   | OUI  | —               | $user       | `managed`                                                                         |
| `modifiedAt`             | TIMESTAMP      | OUI  | —               | NOW         | `managed`                                                                         |
| `modifiedBy`             | VARCHAR(255)   | OUI  | —               | $user       | `managed`                                                                         |

**Indexes** :
- `pk_rules` (`ID`) — primary
- `uk_rules_name` (`name`) — unique
- `ix_rules_status_priority` (`status`, `priority` ASC) — **hot path Easy Rules**

**CHECK constraints** (DDL post-CAP) :
- `priority > 0`

---

## 5. `RULES_CONDITIONNODES`

Arbre de conditions en **STI complet** : `_GROUP`, `_CONDITION`, `_TRAVERSAL`
discriminés par `type` (cf. ADR-002).

| Colonne                          | Type           | NULL  | Clé                                | Default   | Description                                                                       |
| -------------------------------- | -------------- | ----- | ---------------------------------- | --------- | --------------------------------------------------------------------------------- |
| `ID`                             | VARCHAR(36)    | NON   | PK                                 | UUID      | `cuid`                                                                            |
| `rule_ID`                        | VARCHAR(36)    | NON   | FK → Rules.ID                      | —         | Dénormalisation (ADR-006). NOT NULL strict.                                       |
| `parent_ID`                      | VARCHAR(36)    | OUI   | FK → self                          | —         | NULL ⇔ racine de l'arbre de cette rule                                            |
| `sequence`                       | INT            | OUI   | UNIQUE(parent, sequence)           | 0         | Ordre parmi les frères. CHECK >= 0 (DDL).                                         |
| `type`                           | VARCHAR(10)    | NON   | —                                  | —         | Discriminator STI                                                                 |
| `combinator`                     | VARCHAR(5)     | OUI   | —                                  | —         | **Spécifique `_GROUP`** : `_AND` ou `_OR`                                         |
| `factField_source_name`          | VARCHAR(100)   | OUI   | FK (composite) → FactFields        | —         | **Spécifique `_CONDITION`**                                                       |
| `factField_field`                | VARCHAR(100)   | OUI   | FK (composite) → FactFields        | —         | **Spécifique `_CONDITION`**                                                       |
| `operator`                       | VARCHAR(15)    | OUI   | —                                  | —         | **Spécifique `_CONDITION`**                                                       |
| `traversalSource_name`           | VARCHAR(100)   | OUI   | FK → FactSources.name              | —         | **Spécifique `_TRAVERSAL`** (ADR-002)                                             |
| `quantifier`                     | VARCHAR(5)     | OUI   | —                                  | —         | **Spécifique `_TRAVERSAL`** : `_ANY` / `_ALL` / `_NONE`                           |

**Indexes** :
- `pk_conditionnodes` (`ID`) — primary
- `uk_conditionnodes_root` (`rule_ID`) **WHERE `parent_ID IS NULL`** — **partial unique** (garantit racine unique par rule, ADR-004)
- `ix_conditionnodes_rule_parent` (`rule_ID`, `parent_ID`, `sequence`) — parcours arbre
- `ix_conditionnodes_type` (`type`) — filtre rapide
- `ix_conditionnodes_traversal` (`traversalSource_name`) WHERE `type='_TRAVERSAL'`
- `ix_conditionnodes_factfield` (`factField_source_name`, `factField_field`) WHERE `type='_CONDITION'`

**CHECK constraints** (DDL post-CAP) :
- `sequence >= 0`

**Invariants applicatifs (handler Java)** :
- H1 : `type=_GROUP` ⇒ combinator non null, factField/operator/traversalSource/quantifier nuls, children ≥ 1
- H2 : `type=_CONDITION` ⇒ factField + operator non null, autres spécifiques nuls, pas de children
- H3 : `type=_TRAVERSAL` ⇒ traversalSource + quantifier non null, autres spécifiques nuls, children ≥ 1
- H6 : pas de cycle dans `parent`
- H7 : tous les nodes via chaîne `parent` partagent le même `rule_ID`
- H9 : `traversalSource.cardinality = _MANY`
- H10/H11/H12/H13 : règles de cohérence factField↔TRAVERSAL et imbrication hiérarchique cohérente entre TRAVERSAL imbriqués

---

## 6. `RULES_CONDITIONVALUES`

Valeurs typées d'une condition. **Aspect `TypedValue` partagé** (cf. ADR-005).

| Colonne          | Type            | NULL | Clé              | Default | Description                                            |
| ---------------- | --------------- | ---- | ---------------- | ------- | ------------------------------------------------------ |
| `ID`             | VARCHAR(36)     | NON  | PK               | UUID    | `cuid`                                                 |
| `node_ID`        | VARCHAR(36)     | NON  | FK → ConditionNodes.ID | —   | Le node (de type `_CONDITION`) auquel la valeur appartient |
| `sequence`       | INT             | OUI  | —                | 0       | Ordre (utile pour `_IN`, `_BETWEEN`)                   |
| `stringValue`    | VARCHAR(500)    | OUI  | —                | —       | Renseigné si `node.factField.valueType = _STRING`      |
| `integerValue`   | BIGINT          | OUI  | —                | —       | Si `_INTEGER`                                          |
| `decimalValue`   | DECIMAL(30, 10) | OUI  | —                | —       | Si `_DECIMAL`                                          |
| `booleanValue`   | BOOLEAN         | OUI  | —                | —       | Si `_BOOLEAN`                                          |
| `dateValue`      | DATE            | OUI  | —                | —       | Si `_DATE`                                             |
| `timeValue`      | TIME            | OUI  | —                | —       | Si `_TIME`                                             |
| `timestampValue` | TIMESTAMP       | OUI  | —                | —       | Si `_TIMESTAMP`                                        |

**Indexes** :
- `pk_conditionvalues` (`ID`) — primary
- `ix_conditionvalues_node` (`node_ID`, `sequence`) — lecture multi-valeurs

**CHECK constraints** (DDL post-CAP) :
- **D9** : exactement 1 colonne `*Value` non-null par ligne :
  ```sql
  CHECK (
    (CASE WHEN stringValue    IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN integerValue   IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN decimalValue   IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN booleanValue   IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN dateValue      IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN timeValue      IS NOT NULL THEN 1 ELSE 0 END)
  + (CASE WHEN timestampValue IS NOT NULL THEN 1 ELSE 0 END)
  = 1)
  ```
  Note : pour `_IS_NULL`/`_IS_NOT_NULL`, **aucune ligne** `ConditionValues` n'est créée.
- `sequence >= 0`

**Invariants applicatifs (handler Java)** :
- H4 : nb de `values` cohérent avec `operator` (cf. table §1 enum `Operator`)
- H5 : colonne `*Value` remplie ↔ `node.factField.valueType`

---

## 7. `RULES_RULEACTIONS`

Base polymorphique des actions (CTI 1:1, cf. ADR-003).

| Colonne     | Type         | NULL | Clé             | Default | Description                                  |
| ----------- | ------------ | ---- | --------------- | ------- | -------------------------------------------- |
| `ID`        | VARCHAR(36)  | NON  | PK              | UUID    | `cuid`                                       |
| `rule_ID`   | VARCHAR(36)  | NON  | FK → Rules.ID   | —       |                                              |
| `type`      | VARCHAR(15)  | NON  | —               | —       | Discriminator (`_TAG` / `_NOTIFY` / `_FILTER` / `_ENRICH`) |
| `sequence`  | INT          | OUI  | —               | 0       | Ordre d'exécution. CHECK >= 0                |
| `enabled`   | BOOLEAN      | OUI  | —               | TRUE    | Permet de désactiver sans supprimer          |

**Indexes** :
- `pk_ruleactions` (`ID`) — primary
- `ix_ruleactions_rule_seq` (`rule_ID`, `sequence`) — chargement ordonné

**CHECK constraints** (DDL post-CAP) :
- `sequence >= 0`

**Invariants applicatifs (handler Java)** :
- H8 : `type='_X'` ⇒ exactement 1 ligne dans la sous-table correspondante
  (couplé avec D3 qui empêche d'en avoir plus d'une)

---

## 8. `RULES_TAGACTIONS` (CTI 1:1)

| Colonne     | Type         | NULL | Clé                   | Default | Description                                |
| ----------- | ------------ | ---- | --------------------- | ------- | ------------------------------------------ |
| `ID`        | VARCHAR(36)  | NON  | PK                    | UUID    | `cuid`                                     |
| `action_ID` | VARCHAR(36)  | NON  | FK → RuleActions.ID, **UNIQUE** | —       | Garantit le 1:1 (D3)                       |
| `tag`       | VARCHAR(100) | NON  | —                     | —       | Libellé du tag à apposer                   |
| `color`     | VARCHAR(7)   | OUI  | —                     | —       | Format `#RRGGBB`. CHECK regex (DDL).       |

**Indexes** :
- `pk_tagactions` (`ID`)
- `uk_tagactions_action` (`action_ID`) — UNIQUE

**CHECK constraints** :
- `color ~ '^#[0-9A-Fa-f]{6}$'` (NULL toléré)

---

## 9. `RULES_NOTIFYACTIONS` (CTI 1:1)

| Colonne           | Type          | NULL | Clé                   | Default | Description                                |
| ----------------- | ------------- | ---- | --------------------- | ------- | ------------------------------------------ |
| `ID`              | VARCHAR(36)   | NON  | PK                    | UUID    | `cuid`                                     |
| `action_ID`       | VARCHAR(36)   | NON  | FK → RuleActions.ID, **UNIQUE** | —       | Garantit le 1:1 (D3)                       |
| `channel`         | VARCHAR(20)   | NON  | —                     | —       | `SLACK` / `EMAIL` / `TEAMS` (string libre) |
| `target`          | VARCHAR(500)  | NON  | —                     | —       | `#alerts`, `ops@x.fr`, etc.                |
| `subject`         | VARCHAR(200)  | OUI  | —                     | —       | Sujet du message                           |
| `template`        | VARCHAR(5000) | OUI  | —                     | —       | Corps templaté. **Cap dur, pas de LargeString** |
| `minimumSeverity` | VARCHAR(10)   | OUI  | —                     | —       | Seuil avant déclenchement                  |

**Indexes** :
- `pk_notifyactions` (`ID`)
- `uk_notifyactions_action` (`action_ID`) — UNIQUE

---

## 10. `RULES_FILTERACTIONS` (CTI 1:1)

| Colonne     | Type         | NULL | Clé                   | Default | Description                              |
| ----------- | ------------ | ---- | --------------------- | ------- | ---------------------------------------- |
| `ID`        | VARCHAR(36)  | NON  | PK                    | UUID    | `cuid`                                   |
| `action_ID` | VARCHAR(36)  | NON  | FK → RuleActions.ID, **UNIQUE** | —       | Garantit le 1:1 (D3)                     |
| `behaviour` | VARCHAR(10)  | NON  | —                     | —       | `INCLUDE` ou `EXCLUDE`                   |

**Indexes** :
- `pk_filteractions` (`ID`)
- `uk_filteractions_action` (`action_ID`) — UNIQUE

---

## 11. `RULES_ENRICHACTIONS` (CTI 1:1)

Aspect `TypedValue` partagé (cf. ADR-005).

| Colonne                            | Type            | NULL | Clé                              | Default | Description                                |
| ---------------------------------- | --------------- | ---- | -------------------------------- | ------- | ------------------------------------------ |
| `ID`                               | VARCHAR(36)     | NON  | PK                               | UUID    | `cuid`                                     |
| `action_ID`                        | VARCHAR(36)     | NON  | FK → RuleActions.ID, **UNIQUE**  | —       | Garantit le 1:1 (D3)                       |
| `targetFactField_source_name`      | VARCHAR(100)    | NON  | FK (composite) → FactFields      | —       | Source du field cible                      |
| `targetFactField_field`            | VARCHAR(100)    | NON  | FK (composite) → FactFields      | —       | Field cible de l'enrichissement            |
| `stringValue`                      | VARCHAR(500)    | OUI  | —                                | —       | Si `targetFactField.valueType = _STRING`   |
| `integerValue`                     | BIGINT          | OUI  | —                                | —       | Si `_INTEGER`                              |
| `decimalValue`                     | DECIMAL(30, 10) | OUI  | —                                | —       | Si `_DECIMAL`                              |
| `booleanValue`                     | BOOLEAN         | OUI  | —                                | —       | Si `_BOOLEAN`                              |
| `dateValue`                        | DATE            | OUI  | —                                | —       | Si `_DATE`                                 |
| `timeValue`                        | TIME            | OUI  | —                                | —       | Si `_TIME`                                 |
| `timestampValue`                   | TIMESTAMP       | OUI  | —                                | —       | Si `_TIMESTAMP`                            |

**Indexes** :
- `pk_enrichactions` (`ID`)
- `uk_enrichactions_action` (`action_ID`) — UNIQUE
- `ix_enrichactions_target` (`targetFactField_source_name`, `targetFactField_field`)

**CHECK constraints** (DDL post-CAP) :
- **D9** : exactement 1 colonne `*Value` non-null (cf. §6 même clause)

**Invariants applicatifs (handler Java)** :
- H5 : colonne `*Value` remplie ↔ `targetFactField.valueType`

---

## 12. Récapitulatif global

### 12.1 Tables (9 au total)

| Table                  | Lignes attendues   | PK                 | Composition d'enfant |
| ---------------------- | ------------------ | ------------------ | -------------------- |
| `RULES_FACTSOURCES`    | ~10–50             | `name`             | aucun (catalogue)    |
| `RULES_FACTFIELDS`     | ~50–500            | `(source, field)`  | aucun (catalogue)    |
| `RULES_RULES`          | ~10–500            | `ID` (cuid)        | nodes + actions      |
| `RULES_CONDITIONNODES` | ~50–10 000         | `ID`               | enfants + values     |
| `RULES_CONDITIONVALUES`| ~50–20 000         | `ID`               | aucun                |
| `RULES_RULEACTIONS`    | ~10–2 000          | `ID`               | sous-action 1:1      |
| `RULES_TAGACTIONS`     | ~5–500             | `ID`               | aucun                |
| `RULES_NOTIFYACTIONS`  | ~5–500             | `ID`               | aucun                |
| `RULES_FILTERACTIONS`  | ~5–500             | `ID`               | aucun                |
| `RULES_ENRICHACTIONS`  | ~5–500             | `ID`               | aucun                |

### 12.2 Indexes hot-path

| Index                                                                      | Bénéficiaire                          |
| -------------------------------------------------------------------------- | ------------------------------------- |
| `ix_rules_status_priority` (`status`, `priority` ASC)                      | RuleLoader Easy Rules                 |
| `uk_conditionnodes_root` (`rule_ID`) WHERE `parent_ID IS NULL`             | Lookup racine + garantie unicité      |
| `ix_conditionnodes_rule_parent` (`rule_ID`, `parent_ID`, `sequence`)       | Parcours ordonné de l'arbre           |
| `ix_conditionvalues_node` (`node_ID`, `sequence`)                          | Lecture multi-valeurs                 |
| `ix_ruleactions_rule_seq` (`rule_ID`, `sequence`)                          | Chargement ordonné des actions        |
| `ix_factfields_source` (`source_name`)                                     | Front : liste des fields d'une source |
| `uk_<table>actions_action` (`action_ID`) sur les 4 sous-tables             | 1:1 CTI + lookup                      |

### 12.3 Foreign keys

| De                                            | Vers                          | ON DELETE          |
| --------------------------------------------- | ----------------------------- | ------------------ |
| `FactSources.parentSource_name`               | `FactSources.name`            | RESTRICT           |
| `FactFields.source_name`                      | `FactSources.name`            | RESTRICT           |
| `ConditionNodes.rule_ID`                      | `Rules.ID`                    | CASCADE            |
| `ConditionNodes.parent_ID`                    | `ConditionNodes.ID`           | CASCADE            |
| `ConditionNodes.factField_*`                  | `FactFields(source, field)`   | RESTRICT           |
| `ConditionNodes.traversalSource_name`         | `FactSources.name`            | RESTRICT           |
| `ConditionValues.node_ID`                     | `ConditionNodes.ID`           | CASCADE            |
| `RuleActions.rule_ID`                         | `Rules.ID`                    | CASCADE            |
| `TagActions.action_ID`                        | `RuleActions.ID`              | CASCADE            |
| `NotifyActions.action_ID`                     | `RuleActions.ID`              | CASCADE            |
| `FilterActions.action_ID`                     | `RuleActions.ID`              | CASCADE            |
| `EnrichActions.action_ID`                     | `RuleActions.ID`              | CASCADE            |
| `EnrichActions.targetFactField_*`             | `FactFields(source, field)`   | RESTRICT           |

### 12.4 CHECK constraints (DDL post-CAP)

| Table              | Contrainte                                                             |
| ------------------ | ---------------------------------------------------------------------- |
| `Rules`            | `priority > 0`                                                         |
| `ConditionNodes`   | `sequence >= 0`                                                        |
| `ConditionValues`  | exactement 1 colonne `*Value` non-null + `sequence >= 0`               |
| `RuleActions`      | `sequence >= 0`                                                        |
| `TagActions`       | `color ~ '^#[0-9A-Fa-f]{6}$'` (NULL toléré)                            |
| `EnrichActions`    | exactement 1 colonne `*Value` non-null                                 |

### 12.5 Sources externes (non persistées)

Couplage soft via string match :
- `FactSources.name` → entité du CSN courant (ex: `MessageProcessingLogs`)
- `FactFields.field` → attribut CDS sur l'entité source
- `FactSources.expandPath` → path d'association CAP

Validation : **boot check** (`@PostConstruct`) au démarrage Spring
(invariants B1, B2, B3 dans `architecture.md` §6.3).
