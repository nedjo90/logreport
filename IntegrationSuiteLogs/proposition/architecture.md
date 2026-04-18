# Architecture — Rules Engine MPL (proposition Claude)

> **Statut** : proposition de design alternatif, datée 2026-04-17.
> Document de référence couvrant la **persistance + invariants + raisons des choix**.
> Cible moteur : **Easy Rules** (`org.jeasy:easy-rules-core`) sur stack **CAP Java** (Spring Boot 3.5).

---

## 1. Objectif

Persister la définition de **règles déclaratives** appliquées aux
`MessageProcessingLogs` (MPL) de SAP Integration Suite, et fournir au moteur
**Easy Rules** la matière nécessaire pour :

1. Construire dynamiquement un `Predicate<Facts>` par règle.
2. Évaluer chaque règle contre un MPL chargé en CAP avec les bons `expand()`.
3. Déclencher la liste d'**actions** associées en cas de match.

---

## 2. Principes non négociables (rappelés)

| Principe                          | Implication                                                                       |
| --------------------------------- | --------------------------------------------------------------------------------- |
| **100 % relationnel typé**        | Jamais de JSON / LargeString / blob / path encodé pour du structuré.              |
| **Vocabulaire Easy Rules**        | `Rules`, `ConditionNodes`, `RuleActions`. Pas de terme HRF.                       |
| **Catalogue de fields en DB**     | `FactFields` = table CRUD ouverte. Pas d'enum CDS, pas de seed, pas de dérivation CSN. |
| **Priority alignée Easy Rules**   | Tri **ASC** : `priority=1` évalué avant `priority=100`.                           |
| **Mono-tenant**                   | Pas de `tenantId` dans le modèle.                                                 |
| **Pas d'historicité**             | Pas de versioning, pas de soft delete, pas de tables runtime d'audit.             |
| **Scope = règles + actions**      | Pas d'entités runtime (`EvaluationRuns`, `MatchOccurrences`).                     |

---

## 3. Vue d'ensemble du modèle

**9 entités persistées** dans un namespace unique `rules` :

| Domaine             | Entités                                                                       |
| ------------------- | ----------------------------------------------------------------------------- |
| Catalogue           | `FactSources`, `FactFields`                                                   |
| Définition règle    | `Rules`, `ConditionNodes`, `ConditionValues`                                  |
| Actions             | `RuleActions` + `TagActions` / `NotifyActions` / `FilterActions` / `EnrichActions` |

**8 énumérations CDS**, toutes stables et préfixées `_` (cf. ADR-001).

---

## 4. Décisions d'architecture (ADR)

### ADR-001 — Préfixe `_` sur toutes les valeurs d'énumération

**Décision** : toutes les valeurs d'énum CDS portent un préfixe `_`
(`_STRING`, `_DRAFT`, `_GROUP`, `_AND`, `_EQ`, `_TAG`, …).

**Pourquoi** : contrainte du framework CAP / OData. Plusieurs valeurs naturelles
collisionnent avec :
- des types CDS natifs (`STRING`, `INTEGER`, `DECIMAL`, `BOOLEAN`, `DATE`, `TIME`, `TIMESTAMP`),
- des mots réservés SQL ou OData (`AND`, `OR`, `IN`, `BETWEEN`, `IS_NULL`, `NOT_IN`),
- des identifiants Java sensibles.

Préfixer **toutes** les valeurs (et pas seulement celles qui collisionnent)
garantit l'uniformité — un seul mapper côté front/Java au lieu d'une
liste d'exceptions à mémoriser.

**Conséquences** :
- Les valeurs persistées et exposées en JSON contiennent le préfixe
  (ex: `{"status": "_DRAFT"}`).
- Le front doit afficher sans `_` (label localisé) et envoyer avec.
- Tout `default` doit utiliser la valeur préfixée
  (ex: `default '_DRAFT'`, **jamais** `default 'DRAFT'`).

### ADR-002 — STI **complet** pour `ConditionNodes` (pas de CTI pour TRAVERSAL)

**Décision** : les 3 sous-types `_GROUP` / `_CONDITION` / `_TRAVERSAL` vivent
**tous** dans la table `ConditionNodes`, discriminés par la colonne `type`.
Pas de table CTI séparée pour `TRAVERSAL`.

**Alternative écartée** : STI partiel (GROUP + CONDITION dans `ConditionNodes`)
+ CTI 1:1 pour `TRAVERSAL` dans table dédiée `TraversalNodes`.

**Pourquoi STI complet** :
- `ConditionNodes` a déjà 4 colonnes structurellement nullables
  (`combinator`, `factField_source_name`, `factField_field`, `operator`).
  Ajouter `traversalSource_name` + `quantifier` (2 de plus) ne change pas
  l'ordre de grandeur de la sparsité.
- Évite 1 **JOIN systématique** lors de l'évaluation d'un TRAVERSAL
  (qui sera fréquent : `Attachments`, `RunSteps`, `CustomHeaderProperties`…).
- Évite 1 **invariant applicatif** ("type=TRAVERSAL ⇒ ligne CTI existe").
- 1 seul `SELECT * FROM ConditionNodes WHERE rule_ID = X` charge tout l'arbre.

**Trade-off accepté** : 6 colonnes nullables au lieu de 4. Justifié par la
gain en simplicité d'évaluation et de chargement.

### ADR-003 — CTI 1:1 pour les sous-types de `RuleActions`

**Décision** : `RuleActions` reste une **table parent polymorphique**, avec
4 tables CTI 1:1 (`TagActions`, `NotifyActions`, `FilterActions`, `EnrichActions`).

**Pourquoi pas STI complet ici** (contrairement à ADR-002) :
- Les sous-types sont **vraiment hétérogènes** :
  - `TagActions` = 2 colonnes (`tag`, `color`)
  - `NotifyActions` = 5 colonnes (`channel`, `target`, `subject`, `template`, `minimumSeverity`)
  - `FilterActions` = 1 colonne (`behaviour`)
  - `EnrichActions` = 9 colonnes (`targetFactField` + 7 typed values)
- STI complet = ~17 colonnes nullables sur `RuleActions`. Trop sparse.
- Évolutivité : ajouter un type d'action = nouvelle table CTI + nouveau handler
  Java, pas de migration de la table parent.
- 1 seule action exécutée à la fois ⇒ JOIN ciblé sur la sous-table après
  lecture du discriminator. Cardinalité max 10 actions/règle ⇒ négligeable.

**Garantie 1:1 par DB** : `UNIQUE` sur la colonne `action_ID` des 4 sous-tables
(non implémenté dans le design actuel, à corriger).

### ADR-004 — Suppression du shortcut `Rules.rootNode`

**Décision** : pas de colonne `rootNode_ID` sur `Rules`. La racine d'une rule
est définie par `ConditionNodes WHERE rule_ID = X AND parent_ID IS NULL`.

**Alternative écartée** : conserver `Rules.rootNode` (colonne FK).

**Pourquoi le retirer** :
- L'argument "exactement un root garanti par typage" est **faux** :
  `Association to one` autorise NULL et n'empêche pas plusieurs nodes avec
  `parent IS NULL` d'exister pour la même rule.
- Crée un **cycle de FK** Rules → ConditionNodes → Rules. Rend les `cascade`
  ambigus, complique les inserts.
- Crée un **invariant de cohérence supplémentaire** : "rootNode pointe vers
  un ConditionNode appartenant à cette rule ET dont parent IS NULL". Doit être
  vérifié à chaque CREATE/UPDATE.
- Lookup direct via index partiel quasi O(1) :
  ```sql
  CREATE UNIQUE INDEX rules_root_idx
      ON conditionnodes(rule_ID)
      WHERE parent_ID IS NULL;
  ```
  → garantit **en DB** l'unicité de la racine, sans handler Java. Supporté
  par HANA et PostgreSQL.

**Bénéfices** :
- −1 colonne sur `Rules`
- −1 invariant applicatif
- −1 cycle de FK
- +1 garantie d'unicité racine au niveau DB

### ADR-005 — Aspect CDS partagé `TypedValue`

**Décision** : extraire un aspect réutilisable pour les 7 colonnes typées
partagées entre `ConditionValues` et `EnrichActions` :

```cds
aspect TypedValue {
    stringValue    : String(500);
    integerValue   : Integer64;
    decimalValue   : Decimal(30, 10);
    booleanValue   : Boolean;
    dateValue      : Date;
    timeValue      : Time;
    timestampValue : Timestamp;
}
```

**Pourquoi** :
- DRY : 14 lignes dédupliquées.
- Évolution synchronisée : ajouter un type (ex: `_DURATION`) se fait à un
  seul endroit.
- Cohérence garantie entre les deux usages (mêmes longueurs, mêmes précisions).

**Conséquences** : `ConditionValues` et `EnrichActions` héritent de l'aspect.
Au runtime SQL, les colonnes sont matérialisées **directement dans la table
qui inclut l'aspect** (pas de table séparée).

### ADR-006 — Dénormalisation `ConditionNodes.rule_ID`

**Décision** : chaque `ConditionNodes` porte directement `rule_ID`, même si
celui-ci est dérivable en remontant la chaîne `parent`.

**Pourquoi** :
- Hot path Easy Rules : charger l'arbre complet d'une rule en
  **1 seule query** : `SELECT * FROM ConditionNodes WHERE rule_ID = X`.
- Sans dénormalisation : `WITH RECURSIVE` (HANA/Postgres) ou roundtrips
  multiples — plus complexe et plus lent.
- Permet de filtrer rapidement les nodes d'une rule sans calcul.

**Trade-off** : invariant applicatif "tous les nodes liés via la chaîne
`parent` partagent le même `rule_ID`". À enforcer côté handler.

### ADR-007 — `FactSources.expandPath` en colonne DB

**Décision** : conserver la colonne `expandPath: String(200)` (nullable
uniquement pour la racine).

**Justification** :
- `FactSources` est déjà la table déclarative qui répond à "comment accéder
  à cette source". Le path en fait partie.
- Permet l'override par DB sans rebuild si le mapping CSN ↔ path diverge.
- Boot check (`@PostConstruct`) valide que chaque path non-null résout
  effectivement dans le CSN chargé.

**Convention de nommage** : `lowerCamelCase`, segments séparés par `.`
(ex: `attachments`, `runSteps.stepProperties`).

### ADR-008 — Catalogue ouvert (CRUD libre MVP)

**Décision** : `FactSources` et `FactFields` sont peuplés par **CRUD libre**
via OData (admin). Pas de seed automatique, pas de dérivation depuis le CSN.

**Pourquoi** :
- Cohérent avec le principe "pas d'enum CDS pour les fields".
- L'admin garde le contrôle total sur ce qui est exposé comme évaluable.
- Évolutif : ajouter une nouvelle source SAP IS = créer une ligne, pas un patch.

**Trade-off** : risque d'incohérence avec le CSN ⇒ boot check (cf. ADR-007)
+ restriction par rôle reportée à une passe sécurité dédiée.

### ADR-009 — Pas d'historicité

**Décision** : pas de versioning, pas de soft delete, pas de tables `*_HISTORY`,
pas de pattern temporal CDS.

**Pour activer/désactiver une rule** : utiliser le champ `status`
(`_DRAFT` / `_ACTIVE` / `_INACTIVE`).

**Pour audit** : reporté. Si besoin futur, ajouter entités runtime
(`EvaluationRuns`, `MatchOccurrences`) en additif.

### ADR-010 — Pas de multi-tenancy

**Décision** : pas de `tenantId`, pas de scoping. L'application est
**mono-tenant** au MVP.

**Si besoin futur** : refactor coordonné de toutes les entités avec
`tenantId` + clé composite + scoping CAP via `@restrict`.

### ADR-011 — Mono-namespace `rules`

**Décision** : un seul namespace `rules` pour toutes les entités, déclaré
dans chaque fichier CDS.

**Pourquoi** :
- Évite la pollution de 8 namespaces différents à connaître.
- Simplifie les `using` (1 seul import par fichier consommateur).
- L'organisation par fichier reste libre (1 entité = 1 fichier acceptable).

### ADR-012 — Invariants DB-first quand possible

**Décision** : tout ce qui peut être enforced **en DB** doit l'être ; le
reste passe par handlers Java `@Before(CREATE|UPDATE)`.

**En DB** :
- `NOT NULL` sur tout ce qui est structurellement obligatoire.
- `UNIQUE` sur les 1:1 CTI (`action_ID`, `node_ID` pour le shortcut TRAVERSAL si on en garde un).
- `UNIQUE INDEX` partiel sur `(rule_ID) WHERE parent_ID IS NULL` (cf. ADR-004).
- `CHECK` constraints natives via DDL post-CAP :
  - `priority > 0`
  - `sequence >= 0`
  - Exactement 1 colonne `*Value` non-null par ligne `ConditionValues` / `EnrichActions`
  - `color` matches `^#[0-9A-Fa-f]{6}$`
- `@assert.unique` CAP : `Rules.name`, `FactSources.name` (déjà PK), siblings.

**En handler Java** (ce que la DB ne peut pas) :
- Cohérence inter-table (`type=_CONDITION` ⇒ `factField` non null, etc.)
- Cohérence sémantique (`valueType` ↔ `*Value` colonne remplie)
- Acyclicité de la chaîne `parent`
- Cardinality match (`TRAVERSAL` ⇒ `traversalSource.cardinality = _MANY`)
- Cross-source interdit dans un TRAVERSAL
- Nesting TRAVERSAL ≤ 1
- Boot check `expandPath` valide

---

## 5. Schéma CDS proposé (vue d'ensemble)

### 5.1 Énumérations (`db/Rules/Enum.cds`)

```cds
namespace rules;

type ValueType    : String(15) enum {
    _STRING; _INTEGER; _DECIMAL; _BOOLEAN;
    _DATE; _TIME; _TIMESTAMP;
}

type EntityStatus : String(10) enum {
    _DRAFT; _ACTIVE; _INACTIVE;
}

type NodeType     : String(10) enum {
    _GROUP;       // combinateur logique (AND/OR) avec enfants
    _CONDITION;   // feuille : factField + operator + values
    _TRAVERSAL;   // itération sur une collection 1:n
}

type Combinator   : String(5) enum {
    _AND; _OR;
}

type Cardinality  : String(5) enum {
    _ONE;         // 1:1 — accès plat
    _MANY;        // 1:n — nécessite TRAVERSAL
}

type Quantifier   : String(5) enum {
    _ANY; _ALL; _NONE;
}

type Operator     : String(15) enum {
    _EQ; _NE;
    _GT; _GTE; _LT; _LTE;
    _CONTAINS; _STARTS_WITH; _ENDS_WITH;
    _IN; _NOT_IN;
    _BETWEEN; _NOT_BETWEEN;
    _IS_NULL; _IS_NOT_NULL;
}

type ActionType   : String(15) enum {
    _TAG; _NOTIFY; _FILTER; _ENRICH;
}
```

### 5.2 Aspect partagé `TypedValue`

```cds
namespace rules;

aspect TypedValue {
    stringValue    : String(500);
    integerValue   : Integer64;
    decimalValue   : Decimal(30, 10);
    booleanValue   : Boolean;
    dateValue      : Date;
    timeValue      : Time;
    timestampValue : Timestamp;
}
```

### 5.3 Catalogue : `FactSources` + `FactFields`

```cds
using {managed} from '@sap/cds/common';

namespace rules;

entity FactSources : managed {
    key name           : String(100);
        label          : String(200);
        description    : String(500);
        cardinality    : Cardinality not null;

        parentSource   : Association to FactSources;
        parentKeyField : String(100);

        expandPath     : String(200);

        sequence       : Integer default 0;
}

entity FactFields : managed {
    key source      : Association to FactSources not null;
    key field       : String(100);
        valueType   : ValueType not null;
        label       : String(200);
        description : String(500);
        nullable    : Boolean default true;
        sequence    : Integer default 0;
}
```

**Notes** :
- `FactSources.name` = clé naturelle (pas de cuid). Convention : nom technique
  SAP IS au pluriel (`MessageProcessingLogs`, `MessageProcessingLogAttachments`).
- `FactFields` = clé composite `(source.name, field)` matérialisée par CAP en
  `source_name VARCHAR(100) + field VARCHAR(100)`.

### 5.4 Définition de règle : `Rules` + `ConditionNodes` + `ConditionValues`

```cds
using {cuid, managed} from '@sap/cds/common';

namespace rules;

@assert.unique: { byName: [name] }
entity Rules : cuid, managed {
    name        : String(100) not null;
    description : String(500);

    priority    : Integer default 100;       // Easy Rules ASC, > 0
    status      : EntityStatus default '_DRAFT' not null;

    nodes       : Composition of many ConditionNodes
                      on nodes.rule = $self;
    actions     : Composition of many RuleActions
                      on actions.rule = $self;
}

@assert.unique: { siblingOrder: [parent, sequence] }
entity ConditionNodes : cuid {
    rule              : Association to Rules not null;
    parent            : Association to ConditionNodes;
    children          : Composition of many ConditionNodes
                            on children.parent = $self;
    sequence          : Integer default 0;

    type              : NodeType not null;

    // -- spécifique _GROUP --
    combinator        : Combinator;

    // -- spécifique _CONDITION --
    factField         : Association to FactFields;
    operator          : Operator;
    values            : Composition of many ConditionValues
                            on values.node = $self;

    // -- spécifique _TRAVERSAL (STI complet, ADR-002) --
    traversalSource   : Association to FactSources;
    quantifier        : Quantifier;
}

entity ConditionValues : cuid, TypedValue {
    node     : Association to ConditionNodes not null;
    sequence : Integer default 0;
}
```

**Notes** :
- Pas de `Rules.rootNode` (cf. ADR-004). La racine = node avec `parent IS NULL`.
- `ConditionNodes.rule` est dénormalisé (cf. ADR-006) — facile à joindre,
  et hot path.

### 5.5 Actions : `RuleActions` + 4 sous-tables CTI

```cds
using {cuid} from '@sap/cds/common';

namespace rules;

entity RuleActions : cuid {
    rule     : Association to Rules not null;
    type     : ActionType not null;
    sequence : Integer default 0;
    enabled  : Boolean default true;

    tag      : Composition of one TagActions    on tag.action = $self;
    notify   : Composition of one NotifyActions on notify.action = $self;
    filter   : Composition of one FilterActions on filter.action = $self;
    enrich   : Composition of one EnrichActions on enrich.action = $self;
}

@assert.unique: { byAction: [action] }
entity TagActions : cuid {
    action : Association to RuleActions not null;
    tag    : String(100) not null;
    color  : String(7);                    // '#RRGGBB' optionnel
}

@assert.unique: { byAction: [action] }
entity NotifyActions : cuid {
    action          : Association to RuleActions not null;
    channel         : String(20) not null;     // 'SLACK' | 'EMAIL' | 'TEAMS'
    target          : String(500) not null;
    subject         : String(200);
    template        : String(5000);            // cap dur, pas de LargeString
    minimumSeverity : String(10);
}

@assert.unique: { byAction: [action] }
entity FilterActions : cuid {
    action    : Association to RuleActions not null;
    behaviour : String(10) not null;           // 'INCLUDE' | 'EXCLUDE'
}

@assert.unique: { byAction: [action] }
entity EnrichActions : cuid, TypedValue {
    action          : Association to RuleActions not null;
    targetFactField : Association to FactFields not null;
}
```

**Notes** :
- `@assert.unique: { byAction: [action] }` garantit le 1:1 CTI au niveau CAP
  (génère un `UNIQUE` SQL sur la colonne `action_ID`).
- `EnrichActions` réutilise l'aspect `TypedValue` via composition multiple.

---

## 6. Invariants

### 6.1 Enforced par la DB (CAP + DDL)

| # | Contrainte                                                                                  | Mécanisme                                       |
| - | ------------------------------------------------------------------------------------------- | ----------------------------------------------- |
| D1 | NOT NULL sur les colonnes structurellement obligatoires                                   | `not null` CDS                                  |
| D2 | UNIQUE racine par rule                                                                    | `UNIQUE INDEX (rule_ID) WHERE parent_ID IS NULL` (DDL) |
| D3 | UNIQUE 1:1 CTI (sous-actions)                                                              | `@assert.unique: { byAction: [action] }`        |
| D4 | UNIQUE `Rules.name`                                                                        | `@assert.unique: { byName: [name] }`            |
| D5 | UNIQUE siblings (`parent`, `sequence`)                                                     | `@assert.unique: { siblingOrder: [parent, sequence] }` |
| D6 | `priority > 0`                                                                             | `CHECK (priority > 0)` (DDL)                    |
| D7 | `sequence >= 0` partout                                                                    | `CHECK (sequence >= 0)` (DDL, sur 4 tables)     |
| D8 | `color` format `#RRGGBB`                                                                   | `CHECK (color ~ '^#[0-9A-Fa-f]{6}$')` (DDL)     |
| D9 | Exactement 1 colonne `*Value` non-null sur `ConditionValues` et `EnrichActions`            | `CHECK ((CASE WHEN stringValue IS NOT NULL THEN 1 ELSE 0 END) + ... = 1)` (DDL) |

### 6.2 Enforced par handler Java (`@Before CREATE|UPDATE`)

| # | Invariant                                                                                              | Entité cible                       |
| - | ------------------------------------------------------------------------------------------------------ | ---------------------------------- |
| H1 | `type=_GROUP` ⇒ `combinator` non null, `factField/operator/values` absents, `children` non vide        | `ConditionNodes`                   |
| H2 | `type=_CONDITION` ⇒ `factField/operator` non null, autres champs spécifiques nuls, pas de `children`   | `ConditionNodes`                   |
| H3 | `type=_TRAVERSAL` ⇒ `traversalSource/quantifier` non null, autres champs spécifiques nuls, `children` non vide | `ConditionNodes`                   |
| H4 | Cohérence `operator` ↔ cardinalité `values` (cf. table §7)                                            | `ConditionNodes`                   |
| H5 | Colonne `*Value` remplie ↔ `factField.valueType` (ou `targetFactField.valueType`)                     | `ConditionValues`, `EnrichActions` |
| H6 | Pas de cycle dans la chaîne `parent`                                                                   | `ConditionNodes`                   |
| H7 | Tous les nodes d'une rule via chaîne `parent` partagent le même `rule_ID` (cf. ADR-006)                | `ConditionNodes`                   |
| H8 | `RuleActions.type='_X'` ⇒ exactement 1 ligne dans la sous-table correspondante                         | `RuleActions`                      |
| H9 | `traversalSource.cardinality = _MANY`                                                                  | `ConditionNodes`                   |
| H10 | Tous les `factField` descendants d'un `_TRAVERSAL source=X` ont `factField.source = X`                | `ConditionNodes`                   |
| H11 | `factField.source.cardinality = _MANY` ⇒ doit être à l'intérieur d'un `_TRAVERSAL` pointant vers la même source | `ConditionNodes`                   |
| H12 | `factField.source.cardinality = _ONE` ⇒ pas à l'intérieur d'un `_TRAVERSAL`                           | `ConditionNodes`                   |
| H13 | Un `_TRAVERSAL` imbriqué doit pointer un `traversalSource` hiérarchiquement enfant (via `parentSource`) du `traversalSource` du TRAVERSAL ancêtre direct | `ConditionNodes`                   |
| H14 | `FactSources.parentSource` ne forme pas de cycle                                                       | `FactSources`                      |
| H15 | `FactSources.parentSource IS NULL` ⇒ `expandPath IS NULL` ; sinon `expandPath` non null                | `FactSources`                      |

### 6.3 Boot check (`@PostConstruct` Spring)

| # | Vérification                                                                                           |
| - | ------------------------------------------------------------------------------------------------------ |
| B1 | Chaque `FactSources.name` correspond à une entité du CSN courant                                       |
| B2 | Chaque `FactSources.expandPath` non-null résout à un path valide du CSN                                |
| B3 | Chaque `FactFields(source, field)` correspond à un attribut existant sur l'entité du CSN              |

### 6.4 Garde-fous dimensionnels (config applicative)

| Limite                                       | Valeur par défaut |
| -------------------------------------------- | ----------------- |
| Profondeur max de l'arbre                    | 6                 |
| Nombre max de nœuds par règle                | 100               |
| Nombre max d'actions par règle               | 10                |
| Nombre max de valeurs par condition (`IN`)   | 50                |
| Nombre max de `TRAVERSAL` par règle          | 5                 |
| Nombre max de nœuds dans un `TRAVERSAL`      | 10                |

---

## 7. Cardinalité `values` selon `operator`

| Operator                                     | Nb `values` attendu                        |
| -------------------------------------------- | ------------------------------------------ |
| `_EQ`, `_NE`, `_GT`, `_GTE`, `_LT`, `_LTE`   | 1                                          |
| `_CONTAINS`, `_STARTS_WITH`, `_ENDS_WITH`    | 1                                          |
| `_IS_NULL`, `_IS_NOT_NULL`                   | 0                                          |
| `_IN`, `_NOT_IN`                             | ≥ 1                                        |
| `_BETWEEN`, `_NOT_BETWEEN`                   | 2 (sequence 0 = low, sequence 1 = high)    |

---

## 8. Sémantique des associations 1:0..1 (sources optionnelles)

Pour les `FactSources` de `cardinality=_ONE` qui peuvent être absentes
(ex: `MessageProcessingLogErrorInformations`) :

> `_CONDITION (Source, field) _IS_NULL` matche dans **deux cas indistingués** :
> 1. L'association n'existe pas (sous-objet absent).
> 2. L'association existe mais le `field` est NULL.

Pour tous les cas métier MPL connus, ces deux situations sont fonctionnellement
équivalentes ("aucun sujet d'erreur connu"). Si un jour on doit distinguer,
ajouter un opérateur `_PARENT_EXISTS` / `_PARENT_NOT_EXISTS` (extension
additive de l'enum `Operator`).

---

## 9. Indexes (déclarés via `@cds.persistence.index` ou DDL natif)

| Index                                                                  | Usage                                              |
| ---------------------------------------------------------------------- | -------------------------------------------------- |
| `Rules(status, priority ASC)`                                          | Chargement des règles évaluables (Easy Rules)      |
| `ConditionNodes(rule_ID, parent_ID, sequence)`                         | Parcours ordonné de l'arbre                        |
| `ConditionNodes(type)`                                                 | Filtre rapide TRAVERSAL/CONDITION                  |
| `ConditionNodes(rule_ID) WHERE parent_ID IS NULL` **UNIQUE**           | Garantie + lookup racine (ADR-004)                 |
| `ConditionNodes(traversalSource_name) WHERE type='_TRAVERSAL'`         | Lookup TRAVERSAL par source                        |
| `ConditionValues(node_ID, sequence)`                                   | Lecture des valeurs d'une condition                |
| `RuleActions(rule_ID, sequence)`                                       | Chargement des actions d'une règle                 |
| `FactFields(source_name)`                                              | Liste tous les fields d'une source                 |
| `TagActions(action_ID)` / `NotifyActions(action_ID)` / etc. **UNIQUE** | 1:1 CTI                                            |

---

## 10. Flux d'évaluation Easy Rules (rappel)

```
1. RuleLoader
     SELECT FROM Rules WHERE status='_ACTIVE' ORDER BY priority ASC
     deep-load nodes + values + actions + sous-actions
     → List<RuleDefinition>

2. CdsDataAdapter
     - Identifie les FactSources distinctes référencées
     - Construit Select.from(MPL).columns(c -> c.expand(<expandPath>), …)
     - Charge le MPL avec toutes ses associations matérialisées
     → Map<String, Object> mplData

3. FactsBuilder
     - Encapsule mplData dans org.jeasy.rules.api.Facts
     → Facts facts

4. RuleBuilderFactory : pour chaque RuleDefinition
     RuleBuilder.aRule()
        .name(rule.name)
        .priority(rule.priority)
        .when(facts -> TreeEvaluator.evaluate(rootNodeOf(rule), facts))
        .then(facts -> ActionDispatcher.dispatch(rule.actions, facts))
        .build()

5. RulesEngine.fire(rules, facts)
     - Easy Rules trie ASC par priority, exécute en cascade

6. TreeEvaluator.evaluate(node, facts) -- récursif
     switch (node.type) {
       _CONDITION  -> OperatorRegistry.apply(...)
       _GROUP      -> children.allMatch / anyMatch
       _TRAVERSAL  -> collection.stream().<quantifier>(elem -> children.allMatch)
     }

7. ActionDispatcher
     for action in actions ordered by sequence ASC, where enabled :
        switch (action.type) { _TAG / _NOTIFY / _FILTER / _ENRICH }
```

`rootNodeOf(rule)` = `SELECT FROM ConditionNodes WHERE rule_ID = X AND parent_ID IS NULL`
(résolu une fois au load).

---

## 11. Limitations MVP explicites

| Limitation                                          | Levée future                                                |
| --------------------------------------------------- | ----------------------------------------------------------- |
| Mono-tenant                                         | Refonte avec `tenantId` + scoping CAP                       |
| Pas de versioning / soft delete                     | Pattern temporal CDS (`validFrom`, `validTo`) ou tables `*_HISTORY` |
| Pas de runtime audit                                | Entités `EvaluationRuns` + `MatchOccurrences` en additif    |
| Pas de cross-reference depuis un TRAVERSAL          | Étendre `TreeEvaluator` avec pile de contextes              |
| `Quantifier` clos à `{_ANY, _ALL, _NONE}`           | Étendre l'enum (`_EXACTLY_N`, `_AT_LEAST_N`) + UI + evaluator |
| `EnrichAction` statique (pas de bind d'élément)     | Ajouter table `EnrichBindings` + `findNode`                 |
| Pas de MVEL / scripting                             | À éviter ; ajouter `ScriptedConditionNodes` CTI si vraiment nécessaire |
| Pas de sécurité applicative                         | Annotations `@restrict` + rôles CDS                         |
| Catalogue `FactFields` ouvert (CRUD libre)          | Restriction par rôle + workflow d'approbation               |

---

## 12. Choix structurants vs alternatives écartées

| Aspect                                  | Alternative écartée                                | Cette proposition                                        |
| --------------------------------------- | -------------------------------------------------- | -------------------------------------------------------- |
| Nombre d'entités                        | 9 (avec `TraversalNodes` séparée en CTI 1:1)       | **8** (TRAVERSAL fusionné dans `ConditionNodes`)         |
| `TRAVERSAL`                             | CTI 1:1 dans `TraversalNodes`                      | **STI complet** (ADR-002)                                |
| Racine de l'arbre                       | Colonne shortcut `Rules.rootNode` + invariant      | **Lookup via index partiel unique** (ADR-004)            |
| `ConditionValues` / `EnrichActions`     | 7 colonnes dupliquées                              | **Aspect `TypedValue` partagé** (ADR-005)                |
| Préfixe `_` sur enum                    | Implicite / non documenté                          | **ADR-001 explicite**                                    |
| Namespaces                              | Fragmentés (un par fichier)                        | **Mono-namespace `rules`** (ADR-011)                     |
| Invariants                              | Tous en handler Java                               | **9 en DB** + **15 en handler** (DB-first, ADR-012)      |
| UNIQUE 1:1 CTI                          | Garanti uniquement par invariant applicatif       | **`@assert.unique` sur les `action`** (D3)               |
| Index hot-path                          | Documentés mais non implémentés                    | **Déclarés en CDS dès le départ**                        |

---

## 13. Statut

**Version 1.0** — proposition complète, alignée avec les contraintes
non-négociables du projet et les retours d'expérience du débat IA existant.

| Aspect                                | État                                    |
| ------------------------------------- | --------------------------------------- |
| Entités CDS                           | Spécifiées intégralement (§5)           |
| Énumérations                          | Toutes fermées et listées (§5.1)        |
| ADR                                   | 12 ADR documentées (§4)                 |
| Invariants                            | 9 DB + 15 handler + 3 boot (§6)         |
| Indexes                               | 9 indexes déclarés (§9)                 |
| Limitations MVP                       | Explicites (§11)                        |
| Différences avec l'existant           | Tracées (§12)                           |
