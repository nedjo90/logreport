# ERD — Rules Engine MPL (proposition Claude)

> Diagramme entités-relations en notation **Crow's Foot (Mermaid)**.
> Cible : moteur **Easy Rules** sur stack CAP Java.
> Référence schéma : `architecture.md` §5.

---

## 1. ERD complet

```mermaid
erDiagram
    FactSources ||--o{ FactSources : "parentSource (self-ref)"
    FactSources ||--o{ FactFields : "expose (composite key)"
    FactSources ||--o{ ConditionNodes : "traversalSource (TRAVERSAL only)"

    FactFields ||--o{ ConditionNodes : "factField (CONDITION only)"
    FactFields ||--o{ EnrichActions : "targetFactField"

    Rules ||--|{ ConditionNodes : "owns (>=1, root unique)"
    Rules ||--o{ RuleActions : "owns"

    ConditionNodes ||--o{ ConditionNodes : "parent/children (self-ref)"
    ConditionNodes ||--o{ ConditionValues : "values (CONDITION only)"

    RuleActions ||--o| TagActions : "tag (CTI 1:1)"
    RuleActions ||--o| NotifyActions : "notify (CTI 1:1)"
    RuleActions ||--o| FilterActions : "filter (CTI 1:1)"
    RuleActions ||--o| EnrichActions : "enrich (CTI 1:1)"

    FactSources {
        string name PK "VARCHAR(100)"
        string label "VARCHAR(200)"
        string description "VARCHAR(500)"
        string cardinality "_ONE | _MANY (NOT NULL)"
        string parentSource_name FK "self-ref nullable"
        string parentKeyField "VARCHAR(100) nullable"
        string expandPath "VARCHAR(200) nullable=racine seule"
        int sequence "DEFAULT 0"
        timestamp createdAt "managed"
        string createdBy "managed"
        timestamp modifiedAt "managed"
        string modifiedBy "managed"
    }

    FactFields {
        string source_name PK_FK "VARCHAR(100)"
        string field PK "VARCHAR(100)"
        string valueType "_STRING|_INTEGER|... NOT NULL"
        string label "VARCHAR(200)"
        string description "VARCHAR(500)"
        bool nullable "DEFAULT TRUE"
        int sequence "DEFAULT 0"
        timestamp createdAt "managed"
        string createdBy "managed"
        timestamp modifiedAt "managed"
        string modifiedBy "managed"
    }

    Rules {
        string ID PK "UUID cuid"
        string name UK "VARCHAR(100) NOT NULL UNIQUE"
        string description "VARCHAR(500)"
        int priority "DEFAULT 100, CHECK > 0"
        string status "DEFAULT _DRAFT NOT NULL"
        timestamp createdAt "managed"
        string createdBy "managed"
        timestamp modifiedAt "managed"
        string modifiedBy "managed"
    }

    ConditionNodes {
        string ID PK "UUID cuid"
        string rule_ID FK "NOT NULL (denorm, ADR-006)"
        string parent_ID FK "self-ref, NULL=racine"
        int sequence "DEFAULT 0"
        string type "_GROUP|_CONDITION|_TRAVERSAL NOT NULL"
        string combinator "_AND|_OR (GROUP only)"
        string factField_source_name FK "(CONDITION only)"
        string factField_field FK "(CONDITION only)"
        string operator "_EQ|... (CONDITION only)"
        string traversalSource_name FK "(TRAVERSAL only)"
        string quantifier "_ANY|_ALL|_NONE (TRAVERSAL only)"
    }

    ConditionValues {
        string ID PK "UUID cuid"
        string node_ID FK "NOT NULL"
        int sequence "DEFAULT 0"
        string stringValue "VARCHAR(500) nullable"
        bigint integerValue "nullable"
        decimal decimalValue "(30,10) nullable"
        bool booleanValue "nullable"
        date dateValue "nullable"
        time timeValue "nullable"
        timestamp timestampValue "nullable - aspect TypedValue"
    }

    RuleActions {
        string ID PK "UUID cuid"
        string rule_ID FK "NOT NULL"
        string type "_TAG|_NOTIFY|_FILTER|_ENRICH NOT NULL"
        int sequence "DEFAULT 0"
        bool enabled "DEFAULT TRUE"
    }

    TagActions {
        string ID PK "UUID cuid"
        string action_ID FK_UK "NOT NULL UNIQUE (1:1)"
        string tag "VARCHAR(100) NOT NULL"
        string color "VARCHAR(7) nullable, CHECK regex hex"
    }

    NotifyActions {
        string ID PK "UUID cuid"
        string action_ID FK_UK "NOT NULL UNIQUE (1:1)"
        string channel "VARCHAR(20) NOT NULL"
        string target "VARCHAR(500) NOT NULL"
        string subject "VARCHAR(200)"
        string template "VARCHAR(5000)"
        string minimumSeverity "VARCHAR(10)"
    }

    FilterActions {
        string ID PK "UUID cuid"
        string action_ID FK_UK "NOT NULL UNIQUE (1:1)"
        string behaviour "INCLUDE|EXCLUDE NOT NULL"
    }

    EnrichActions {
        string ID PK "UUID cuid"
        string action_ID FK_UK "NOT NULL UNIQUE (1:1)"
        string targetFactField_source_name FK "NOT NULL"
        string targetFactField_field FK "NOT NULL"
        string stringValue "nullable - aspect TypedValue"
        bigint integerValue "nullable"
        decimal decimalValue "(30,10) nullable"
        bool booleanValue "nullable"
        date dateValue "nullable"
        time timeValue "nullable"
        timestamp timestampValue "nullable"
    }
```

---

## 2. Légende cardinalité (Crow's Foot Mermaid)

| Symbole         | Signification                                        |
| --------------- | ---------------------------------------------------- |
| `\|\|--\|\|`    | Exactement 1 vers exactement 1                       |
| `\|\|--o{`      | 1 obligatoire vers 0..N (0..plusieurs)               |
| `\|\|--\|{`     | 1 obligatoire vers 1..N (au moins 1, plusieurs)      |
| `\|\|--o\|`     | 1 obligatoire vers 0..1 (optionnel CTI 1:1)          |
| `}o--o{`        | M:N                                                  |

**Exemple de lecture** : `Rules ||--|{ ConditionNodes` =
"1 Rule possède au moins 1 ConditionNode (la racine), pouvant en avoir plusieurs".

---

## 3. Vue conceptuelle simplifiée

```mermaid
erDiagram
    CATALOGUE }|--|| RULES : "alimente"
    RULES ||--|{ ARBRE_CONDITIONS : "evalue"
    RULES ||--o{ ACTIONS : "declenche"
    ACTIONS ||--|| MPL_RUNTIME : "applique"

    CATALOGUE {
        string FactSources "MPL, Attachments, ErrorInfo, ..."
        string FactFields "Status, Sender, Name, ..."
    }
    RULES {
        string nom
        int priority
        string status
    }
    ARBRE_CONDITIONS {
        string GROUP "AND/OR"
        string CONDITION "field op values"
        string TRAVERSAL "ANY/ALL/NONE sur collection"
    }
    ACTIONS {
        string TAG "tag + color"
        string NOTIFY "channel + target"
        string FILTER "INCLUDE/EXCLUDE"
        string ENRICH "field + value"
    }
    MPL_RUNTIME {
        string source "MessageProcessingLog evalue runtime"
    }
```

---

## 4. Sources externes (non persistées)

Les `MessageProcessingLogs` SAP Integration Suite **ne sont pas modélisées
dans la DB** : elles vivent dans le système source SAP IS et sont chargées
au runtime via CAP avec `expand(...)`.

Le couplage avec le modèle Rules est **par string** :

```
FactSources.name      ───soft FK───►  entité SAP IS dans le CSN
FactFields.field      ───soft FK───►  attribut SAP IS dans le CSN
FactSources.expandPath ──soft FK───►  path d'association CAP
```

→ Validation par **boot check** (`@PostConstruct`) au démarrage Spring
(invariants B1, B2, B3 dans `architecture.md` §6.3).

---

## 5. Vue d'héritage (STI / CTI)

```mermaid
graph TD
    subgraph STI[STI complet - 1 table]
        CN[ConditionNodes]
        CN -->|type=_GROUP| G["combinator AND/OR<br/>+ children"]
        CN -->|type=_CONDITION| C["factField + operator<br/>+ values"]
        CN -->|type=_TRAVERSAL| T["traversalSource + quantifier<br/>+ children"]
    end

    subgraph CTI[CTI 1:1 - 4 tables]
        RA[RuleActions]
        RA -->|type=_TAG, 1:1| TA[TagActions]
        RA -->|type=_NOTIFY, 1:1| NA[NotifyActions]
        RA -->|type=_FILTER, 1:1| FA[FilterActions]
        RA -->|type=_ENRICH, 1:1| EA[EnrichActions]
    end
```

**Cf. ADR-002 (STI complet pour ConditionNodes)** et **ADR-003 (CTI 1:1 pour RuleActions)**.

---

## 6. Patterns de relation utilisés

### 6.1 Self-référence

- `FactSources.parentSource → FactSources` (hiérarchie sources, racine = NULL)
- `ConditionNodes.parent → ConditionNodes` (arbre de conditions, racine = NULL)

**Garde-fou** : invariants H6 (acyclicité ConditionNodes) et H14
(acyclicité FactSources) — handler Java.

### 6.2 Composition (parent-enfant lifecycle)

- `Rules` *contient* `ConditionNodes` (les nodes meurent avec la rule)
- `Rules` *contient* `RuleActions`
- `ConditionNodes` *contient* `ConditionValues`
- `ConditionNodes` *contient* `ConditionNodes` (children)
- `RuleActions` *contient* (1:1) `TagActions` / `NotifyActions` / `FilterActions` / `EnrichActions`

CAP : `Composition of many` ou `Composition of one`.
SQL : `ON DELETE CASCADE` à matérialiser (CAP le génère pour les compositions).

### 6.3 Association (référence sans ownership)

- `FactFields → FactSources` (un field appartient à une source)
- `ConditionNodes → FactFields` (CONDITION pointe vers un field)
- `ConditionNodes → FactSources` (TRAVERSAL pointe vers une source)
- `EnrichActions → FactFields` (cible de l'enrichissement)

CAP : `Association to`. SQL : `ON DELETE RESTRICT` (par défaut) — empêche
de supprimer un field/source utilisé par une rule.

### 6.4 Clé naturelle composite

`FactFields(source_name, field)` — pas de surrogate, le couple métier **est**
la clé. Matérialisée par CAP en 2 colonnes `source_name` + `field`.

### 6.5 Clé surrogate (cuid)

Toutes les autres entités : UUID auto-généré (`cuid` aspect CAP).
Stable pour les API REST/OData, immuable même si les colonnes métier changent.

---

## 7. Récapitulatif relations

| De                 | Vers                | Type           | Cardinalité | Composition? |
| ------------------ | ------------------- | -------------- | ----------- | ------------ |
| `FactSources`      | `FactSources`       | self           | 0..1 → 0..N | non          |
| `FactSources`      | `FactFields`        | catalogue      | 1 → 0..N    | non          |
| `FactSources`      | `ConditionNodes`    | TRAVERSAL ref  | 1 → 0..N    | non          |
| `FactFields`       | `ConditionNodes`    | CONDITION ref  | 1 → 0..N    | non          |
| `FactFields`       | `EnrichActions`     | target         | 1 → 0..N    | non          |
| `Rules`            | `ConditionNodes`    | owns nodes     | 1 → 1..N    | **oui**      |
| `Rules`            | `RuleActions`       | owns actions   | 1 → 0..N    | **oui**      |
| `ConditionNodes`   | `ConditionNodes`    | parent/children| 0..1 → 0..N | **oui**      |
| `ConditionNodes`   | `ConditionValues`   | values         | 1 → 0..N    | **oui**      |
| `RuleActions`      | `TagActions`        | CTI 1:1        | 1 → 0..1    | **oui**      |
| `RuleActions`      | `NotifyActions`     | CTI 1:1        | 1 → 0..1    | **oui**      |
| `RuleActions`      | `FilterActions`     | CTI 1:1        | 1 → 0..1    | **oui**      |
| `RuleActions`      | `EnrichActions`     | CTI 1:1        | 1 → 0..1    | **oui**      |
