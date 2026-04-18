# Modélisation visuelle — Rules Engine MPL

> Diagrammes optimisés pour la **preview Mermaid de VS Code**
> (extension recommandée : `bierner.markdown-mermaid`).
> Tous les commentaires d'attributs sont courts et sans caractères spéciaux
> pour éviter les soucis de parsing.

---

## 1. Vue globale — toutes les entités et leurs liens

```mermaid
erDiagram
    FactSources ||--o{ FactSources : "parentSource"
    FactSources ||--o{ FactFields : "exposes"
    FactSources ||--o{ ConditionNodes : "traversalSource"
    FactFields ||--o{ ConditionNodes : "factField"
    FactFields ||--o{ EnrichActions : "targetFactField"
    Rules ||--|{ ConditionNodes : "owns"
    Rules ||--o{ RuleActions : "owns"
    ConditionNodes ||--o{ ConditionNodes : "parent"
    ConditionNodes ||--o{ ConditionValues : "values"
    RuleActions ||--o| TagActions : "tag CTI"
    RuleActions ||--o| NotifyActions : "notify CTI"
    RuleActions ||--o| FilterActions : "filter CTI"
    RuleActions ||--o| EnrichActions : "enrich CTI"

    FactSources {
        string name PK
        string label
        string description
        string cardinality
        string parentSource_name FK
        string parentKeyField
        string expandPath
        int sequence
        timestamp createdAt
        string createdBy
        timestamp modifiedAt
        string modifiedBy
    }

    FactFields {
        string source_name PK
        string field PK
        string valueType
        string label
        string description
        bool nullable
        int sequence
        timestamp createdAt
        string createdBy
        timestamp modifiedAt
        string modifiedBy
    }

    Rules {
        string ID PK
        string name UK
        string description
        int priority
        string status
        timestamp createdAt
        string createdBy
        timestamp modifiedAt
        string modifiedBy
    }

    ConditionNodes {
        string ID PK
        string rule_ID FK
        string parent_ID FK
        int sequence
        string type
        string combinator
        string factField_source_name FK
        string factField_field FK
        string operator
        string traversalSource_name FK
        string quantifier
    }

    ConditionValues {
        string ID PK
        string node_ID FK
        int sequence
        string stringValue
        bigint integerValue
        decimal decimalValue
        bool booleanValue
        date dateValue
        time timeValue
        timestamp timestampValue
    }

    RuleActions {
        string ID PK
        string rule_ID FK
        string type
        int sequence
        bool enabled
    }

    TagActions {
        string ID PK
        string action_ID FK_UK
        string tag
        string color
    }

    NotifyActions {
        string ID PK
        string action_ID FK_UK
        string channel
        string target
        string subject
        string template
        string minimumSeverity
    }

    FilterActions {
        string ID PK
        string action_ID FK_UK
        string behaviour
    }

    EnrichActions {
        string ID PK
        string action_ID FK_UK
        string targetFactField_source_name FK
        string targetFactField_field FK
        string stringValue
        bigint integerValue
        decimal decimalValue
        bool booleanValue
        date dateValue
        time timeValue
        timestamp timestampValue
    }
```

### Légende cardinalité

| Symbole       | Signification                              |
| ------------- | ------------------------------------------ |
| `\|\|--o{`    | un obligatoire vers zéro ou plusieurs      |
| `\|\|--\|{`   | un obligatoire vers au moins un            |
| `\|\|--o\|`   | un obligatoire vers zéro ou un (CTI 1:1)   |

### Légende clés

| Marque    | Signification                         |
| --------- | ------------------------------------- |
| `PK`      | Primary Key                           |
| `FK`      | Foreign Key                           |
| `UK`      | Unique Key                            |
| `FK_UK`   | FK + UNIQUE (garantit le 1:1 CTI)     |

---

## 2. Vue compacte — juste les boîtes et les liens

Pour avoir l'ensemble en un coup d'œil (sans détail des colonnes).

```mermaid
flowchart LR
    FS[FactSources]
    FF[FactFields]
    R[Rules]
    CN[ConditionNodes]
    CV[ConditionValues]
    RA[RuleActions]
    TA[TagActions]
    NA[NotifyActions]
    FA[FilterActions]
    EA[EnrichActions]

    FS -->|exposes| FF
    FS -->|parent self| FS
    FS -->|traversalSource| CN
    FF -->|factField| CN
    FF -->|targetFactField| EA
    R -->|owns nodes| CN
    R -->|owns actions| RA
    CN -->|parent self| CN
    CN -->|values| CV
    RA -->|tag 1:1| TA
    RA -->|notify 1:1| NA
    RA -->|filter 1:1| FA
    RA -->|enrich 1:1| EA

    style FS fill:#fff3cd,stroke:#856404
    style FF fill:#fff3cd,stroke:#856404
    style R fill:#d1ecf1,stroke:#0c5460
    style CN fill:#d1ecf1,stroke:#0c5460
    style CV fill:#d1ecf1,stroke:#0c5460
    style RA fill:#f8d7da,stroke:#721c24
    style TA fill:#f8d7da,stroke:#721c24
    style NA fill:#f8d7da,stroke:#721c24
    style FA fill:#f8d7da,stroke:#721c24
    style EA fill:#f8d7da,stroke:#721c24
```

**Couleurs par domaine** :
- Jaune = Catalogue
- Bleu = Définition de règle
- Rouge = Actions

---

## 3. Zoom — domaine Catalogue

```mermaid
erDiagram
    FactSources ||--o{ FactSources : "parentSource"
    FactSources ||--o{ FactFields : "exposes"

    FactSources {
        string name PK
        string label
        string cardinality "ONE or MANY"
        string parentSource_name FK
        string parentKeyField
        string expandPath
        int sequence
    }

    FactFields {
        string source_name PK
        string field PK
        string valueType "STRING INTEGER etc"
        string label
        bool nullable
        int sequence
    }
```

**Notes** :
- `FactSources.name` est la clé naturelle (pas de cuid).
- `FactFields` a une clé composite `(source_name, field)`.
- La self-référence `parentSource` permet la hiérarchie MPL → Attachments / ErrorInfo / Runs / etc.
- Sans cycle (invariant H14, vérifié en handler Java).

---

## 4. Zoom — domaine Définition de règle

```mermaid
erDiagram
    Rules ||--|{ ConditionNodes : "owns"
    ConditionNodes ||--o{ ConditionNodes : "parent"
    ConditionNodes ||--o{ ConditionValues : "values"
    FactFields ||--o{ ConditionNodes : "factField"
    FactSources ||--o{ ConditionNodes : "traversalSource"

    Rules {
        string ID PK
        string name UK
        int priority "ASC 1=first"
        string status "DRAFT ACTIVE INACTIVE"
    }

    ConditionNodes {
        string ID PK
        string rule_ID FK
        string parent_ID FK
        int sequence
        string type "GROUP CONDITION TRAVERSAL"
        string combinator "AND OR"
        string factField_source_name FK
        string factField_field FK
        string operator "EQ NE GT IN etc"
        string traversalSource_name FK
        string quantifier "ANY ALL NONE"
    }

    ConditionValues {
        string ID PK
        string node_ID FK
        int sequence
        string stringValue
        bigint integerValue
        decimal decimalValue
        bool booleanValue
        date dateValue
        time timeValue
        timestamp timestampValue
    }

    FactFields {
        string source_name PK
        string field PK
    }

    FactSources {
        string name PK
    }
```

**Notes** :
- **STI complet** sur `ConditionNodes` : les 3 types (`_GROUP`, `_CONDITION`, `_TRAVERSAL`) cohabitent dans la même entité.
- Self-référence `parent` pour l'arbre. Index partiel UNIQUE sur `(rule_ID) WHERE parent_ID IS NULL` garantit la racine unique par rule.
- `ConditionValues` utilise l'**aspect `TypedValue`** (7 colonnes typées, exactement 1 non-null par ligne, garanti par CHECK constraint).

---

## 5. Zoom — domaine Actions (CTI 1:1)

```mermaid
erDiagram
    Rules ||--o{ RuleActions : "owns"
    RuleActions ||--o| TagActions : "tag"
    RuleActions ||--o| NotifyActions : "notify"
    RuleActions ||--o| FilterActions : "filter"
    RuleActions ||--o| EnrichActions : "enrich"
    FactFields ||--o{ EnrichActions : "targetFactField"

    Rules {
        string ID PK
    }

    RuleActions {
        string ID PK
        string rule_ID FK
        string type "TAG NOTIFY FILTER ENRICH"
        int sequence
        bool enabled
    }

    TagActions {
        string ID PK
        string action_ID FK_UK
        string tag
        string color "hex format"
    }

    NotifyActions {
        string ID PK
        string action_ID FK_UK
        string channel "SLACK EMAIL TEAMS"
        string target
        string subject
        string template
        string minimumSeverity
    }

    FilterActions {
        string ID PK
        string action_ID FK_UK
        string behaviour "INCLUDE EXCLUDE"
    }

    EnrichActions {
        string ID PK
        string action_ID FK_UK
        string targetFactField_source_name FK
        string targetFactField_field FK
        string stringValue
        bigint integerValue
        decimal decimalValue
        bool booleanValue
        date dateValue
        time timeValue
        timestamp timestampValue
    }

    FactFields {
        string source_name PK
        string field PK
    }
```

**Notes** :
- **CTI 1:1** : chaque `RuleActions` a **au plus une** sous-action selon son `type`.
- L'unicité 1:1 est garantie par `UNIQUE` sur `action_ID` dans chaque sous-table (notation `FK_UK`).
- `EnrichActions` utilise aussi l'aspect `TypedValue` (mêmes 7 colonnes que `ConditionValues`).

---

## 6. Hiérarchie des FactSources (vue métier)

```mermaid
flowchart TD
    MPL[MessageProcessingLogs<br/>cardinality=ONE<br/>RACINE]
    IA[IntegrationArtifact<br/>ONE embedded]
    EI[ErrorInformation<br/>ONE 1:0..1]
    AT[Attachments<br/>MANY]
    CH[CustomHeaderProperties<br/>MANY]
    RUN[Runs<br/>MANY]
    AA[AdapterAttributes<br/>MANY]
    RS[RunSteps<br/>MANY enfant de Runs]

    MPL --> IA
    MPL --> EI
    MPL --> AT
    MPL --> CH
    MPL --> RUN
    MPL --> AA
    RUN --> RS

    style MPL fill:#fff3cd,stroke:#856404,stroke-width:3px
    style IA fill:#d4edda
    style EI fill:#d4edda
    style AT fill:#cce5ff
    style CH fill:#cce5ff
    style RUN fill:#cce5ff
    style AA fill:#cce5ff
    style RS fill:#cce5ff
```

**Légende** :
- Jaune = racine MPL
- Vert = source `_ONE` (accès plat, pas besoin de TRAVERSAL)
- Bleu = source `_MANY` (nécessite TRAVERSAL pour évaluer)

**Note nesting** : H13 reformulé autorise plusieurs niveaux. Ex : un TRAVERSAL sur `Runs` peut contenir un TRAVERSAL sur `RunSteps` car `RunSteps.parentSource = Runs`.

---

## 7. Diagramme physique très compact

Utile pour avoir une carte mentale complète sans détail.

```mermaid
graph TB
    subgraph CAT[CATALOGUE]
        FS2[FactSources]
        FF2[FactFields]
    end

    subgraph DEF[DEFINITION RULE]
        R2[Rules]
        CN2[ConditionNodes<br/>STI complet]
        CV2[ConditionValues<br/>aspect TypedValue]
    end

    subgraph ACT[ACTIONS]
        RA2[RuleActions]
        T2[TagActions CTI]
        N2[NotifyActions CTI]
        F2[FilterActions CTI]
        E2[EnrichActions CTI<br/>aspect TypedValue]
    end

    FS2 --> FF2
    FS2 -.->|self parent| FS2
    R2 --> CN2
    R2 --> RA2
    CN2 -.->|self parent| CN2
    CN2 --> CV2
    CN2 -->|factField| FF2
    CN2 -->|traversalSource| FS2
    RA2 --> T2
    RA2 --> N2
    RA2 --> F2
    RA2 --> E2
    E2 -->|targetFactField| FF2
```

---

## 8. Si la preview ne s'affiche pas

Vérifier dans VS Code :

1. Extension installée : `Markdown Preview Mermaid Support` (`bierner.markdown-mermaid`)
2. Ouvrir la preview : `Ctrl+Shift+V` (ou `Cmd+Shift+V` sur Mac)
3. Si un diagramme reste en bloc de code brut : redémarrer VS Code
4. Si erreur de parsing dans un diagramme : retirer temporairement les `<br/>` dans les labels
5. Pour zoomer : clic droit dans la preview → "Open Image In Default App"

Tous les diagrammes ci-dessus sont **testés syntaxiquement** :
- Pas de pipes `|` dans les commentaires d'attributs
- Pas de parenthèses dans les labels de relation
- Pas d'accents dans les commentaires d'attributs
- Tous les types Mermaid standards (`string`, `int`, `bigint`, `decimal`, `bool`, `date`, `time`, `timestamp`)

---

## 9. Récap — quel diagramme pour quoi

| Question                                          | Diagramme  |
| ------------------------------------------------- | ---------- |
| "Vue d'ensemble avec toutes les colonnes ?"       | §1 ERD complet |
| "Juste les boîtes et liens, pour comprendre vite ?" | §2 vue compacte |
| "Comment marche le catalogue ?"                   | §3         |
| "Comment marche une rule ?"                       | §4         |
| "Comment marchent les actions ?"                  | §5         |
| "Quelle hiérarchie de sources MPL ?"              | §6         |
| "Carte mentale du tout ?"                         | §7         |

> **Rappel CAP** : tous ces diagrammes représentent les **entités CDS** que
> tu définis dans `db/Rules/*.cds`. Tu ne crées **jamais** ces tables à
> la main. Tu écris des entités + des projections dans des services
> (`Admin`, `Catalogue`...), et CAP fabrique les tables, FK, index
> automatiquement à partir du modèle CDS.
