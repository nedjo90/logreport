# Diagrammes complémentaires — Rules Engine MPL

> Diagrammes Mermaid au-delà de l'ERD principal (cf. `erd.md`) : flux
> d'évaluation, cycle de vie, comparaisons d'approches, vues métier.

---

## 1. Flux d'évaluation Easy Rules — diagramme de séquence

Vue end-to-end : du déclenchement à l'exécution des actions sur **un MPL**.

```mermaid
sequenceDiagram
    autonumber
    participant Caller as "Caller<br/>(REST/event/scheduler)"
    participant RL as RuleLoader
    participant DB as "Database<br/>(RULES_*)"
    participant CDA as CdsDataAdapter
    participant SAP as "SAP IS<br/>(MPL externe)"
    participant FB as FactsBuilder
    participant RBF as RuleBuilderFactory
    participant ER as "Easy Rules<br/>RulesEngine"
    participant TE as TreeEvaluator
    participant AD as ActionDispatcher

    Caller->>RL: evaluateForMpl(messageGuid)
    RL->>DB: SELECT FROM RULES_RULES<br/>WHERE status='_ACTIVE'<br/>ORDER BY priority ASC
    DB-->>RL: List<RuleRow>
    RL->>DB: deep-load nodes, values, actions, sub-actions
    DB-->>RL: arbres + actions
    RL->>RL: build List<RuleDefinition>

    RL->>CDA: loadMpl(guid, requiredSources)
    CDA->>CDA: build expand() depuis FactSources.expandPath
    CDA->>SAP: SELECT MPL WHERE guid=X<br/>WITH expand(attachments, errorInformation, ...)
    SAP-->>CDA: MPL avec associations matérialisées
    CDA-->>FB: Map<String, Object> mplData

    FB-->>RBF: org.jeasy.rules.api.Facts

    loop pour chaque RuleDefinition
        RBF->>RBF: RuleBuilder.aRule()<br/>.when(facts -> TreeEvaluator.evaluate(root, facts))<br/>.then(facts -> ActionDispatcher.dispatch(actions, facts))
    end

    RBF->>ER: rules + facts
    ER->>ER: tri ASC par priority

    loop pour chaque rule (ASC priority)
        ER->>TE: evaluate(rootNode, facts)
        TE->>TE: récursion GROUP / CONDITION / TRAVERSAL
        TE-->>ER: boolean match
        alt match=true
            ER->>AD: dispatch(actions, facts)
            loop pour chaque action ordered by sequence ASC, enabled=true
                AD->>AD: switch(type) -> handler<br/>(TAG / NOTIFY / FILTER / ENRICH)
            end
        end
    end

    ER-->>Caller: EvaluationResult
```

---

## 2. Algorithme TreeEvaluator — flowchart récursif

```mermaid
flowchart TD
    Start([evaluate node, facts]) --> CheckType{node.type ?}

    CheckType -->|_GROUP| GroupEval[Récupère children<br/>tries par sequence]
    GroupEval --> GroupCombi{combinator ?}
    GroupCombi -->|_AND| AndAll[children.allMatch<br/>court-circuit sur false]
    GroupCombi -->|_OR| OrAny[children.anyMatch<br/>court-circuit sur true]
    AndAll --> ReturnGroup([return boolean])
    OrAny --> ReturnGroup

    CheckType -->|_CONDITION| CondEval[Lookup factField source + field<br/>via expandPath]
    CondEval --> ReadValue[Reflect: object.field]
    ReadValue --> ApplyOp["OperatorRegistry.apply(<br/>operator, value, conditionValues<br/>)"]
    ApplyOp --> ReturnCond([return boolean])

    CheckType -->|_TRAVERSAL| TravEval[Récupère collection<br/>via traversalSource.expandPath]
    TravEval --> EmptyCheck{collection vide ?}
    EmptyCheck -->|oui| EmptyResult{quantifier ?}
    EmptyResult -->|_ANY| ReturnFalse([return false])
    EmptyResult -->|_ALL| ReturnTrue([return true])
    EmptyResult -->|_NONE| ReturnTrue
    EmptyCheck -->|non| LoopElems[pour chaque element]
    LoopElems --> ScopedFacts[scopedFacts = facts +<br/>traversalSource -> element]
    ScopedFacts --> EvalChildren["children.allMatch(<br/>c -> evaluate(c, scopedFacts)<br/>)"]
    EvalChildren --> Aggregate{quantifier ?}
    Aggregate -->|_ANY| AnyMatch[results.anyMatch]
    Aggregate -->|_ALL| AllMatch[results.allMatch]
    Aggregate -->|_NONE| NoneMatch[results.noneMatch]
    AnyMatch --> ReturnTrav([return boolean])
    AllMatch --> ReturnTrav
    NoneMatch --> ReturnTrav
```

---

## 3. Cycle de vie d'une Rule — state machine

```mermaid
stateDiagram-v2
    [*] --> _DRAFT : CREATE

    _DRAFT --> _DRAFT : UPDATE (libre)
    _DRAFT --> _ACTIVE : activate (handler valide invariants)
    _DRAFT --> [*] : DELETE (cascade nodes + actions)

    _ACTIVE --> _ACTIVE : UPDATE (re-validation invariants)
    _ACTIVE --> _INACTIVE : deactivate (manuel)
    _ACTIVE --> [*] : DELETE

    _INACTIVE --> _ACTIVE : reactivate
    _INACTIVE --> _DRAFT : revertToDraft (cas rare)
    _INACTIVE --> [*] : DELETE

    note right of _DRAFT
        Ignorée par RuleLoader.
        Édition libre, structure
        peut être incomplète.
    end note

    note right of _ACTIVE
        Chargée par RuleLoader.
        Tous les invariants
        H1-H15 validés.
    end note

    note right of _INACTIVE
        Ignorée par RuleLoader.
        Garde la définition pour
        réactivation future.
    end note
```

---

## 4. Comparaison STI vs CTI — visuel

### 4.1 STI complet (choisi pour ConditionNodes — ADR-002)

```
┌──────────────────────────────────────────────────────────────────────┐
│ ConditionNodes                                                        │
├──────────────────────────────────────────────────────────────────────┤
│ ID │ rule │ parent │ type      │ comb │ ff_src │ ff_fld │ op │ tsrc │ q │
├────┼──────┼────────┼───────────┼──────┼────────┼────────┼────┼──────┼───┤
│ n1 │ r1   │ NULL   │ GROUP     │ AND  │ NULL   │ NULL   │ -- │ NULL │ - │
│ n2 │ r1   │ n1     │ CONDITION │ NULL │ MPL    │ Status │ EQ │ NULL │ - │
│ n3 │ r1   │ n1     │ TRAVERSAL │ NULL │ NULL   │ NULL   │ -- │ Atts │ ANY │
│ n4 │ r1   │ n3     │ CONDITION │ NULL │ Atts   │ Name   │ EQ │ NULL │ - │
└──────────────────────────────────────────────────────────────────────┘

✅ 1 SELECT charge tout l'arbre
✅ Pas de JOIN pour évaluer un TRAVERSAL
⚠️  ~6 colonnes nullables sur chaque ligne (acceptable, sparse columns)
```

### 4.2 STI partiel + CTI 1:1 (design existant — rejeté)

```
┌─────────────────────────────────────────────┐    ┌────────────────────────┐
│ ConditionNodes                              │    │ TraversalNodes (CTI)   │
├─────────────────────────────────────────────┤    ├────────────────────────┤
│ ID │ rule │ parent │ type      │ ff │ op │ │    │ node │ tsrc │ quant   │
├────┼──────┼────────┼───────────┼────┼────┤ │    ├──────┼──────┼─────────┤
│ n1 │ r1   │ NULL   │ GROUP     │ -- │ -- │ │    │ n3   │ Atts │ ANY     │
│ n2 │ r1   │ n1     │ CONDITION │ ✓  │ EQ │ │    └──────────────────────┘
│ n3 │ r1   │ n1     │ TRAVERSAL │ -- │ -- │ │             ▲
│ n4 │ r1   │ n3     │ CONDITION │ ✓  │ EQ │ │             │ JOIN systématique
└─────────────────────────────────────────────┘             │ pour évaluer
                                                             │ un TRAVERSAL
⚠️  +1 invariant : "type=TRAVERSAL ⇒ row CTI exists"
⚠️  +1 JOIN sur chaque évaluation TRAVERSAL
✅ -2 colonnes nullables sur ConditionNodes
```

### 4.3 CTI 1:1 (gardé pour RuleActions — ADR-003)

```
┌────────────────────┐
│ RuleActions        │
├────────────────────┤
│ ID │ rule │ type   │
├────┼──────┼────────┤        ┌──────────────────────┐
│ a1 │ r1   │ TAG    │ ──1:1──│ TagActions (2 cols)  │
│ a2 │ r1   │ NOTIFY │ ──1:1──│ NotifyActions (5 c.) │
│ a3 │ r1   │ FILTER │ ──1:1──│ FilterActions (1 c.) │
│ a4 │ r1   │ ENRICH │ ──1:1──│ EnrichActions (9 c.) │
└────────────────────┘        └──────────────────────┘

Hétérogénéité forte : 2/5/1/9 colonnes différentes par sous-type
✅ Pas de table à 17 colonnes nullables
✅ Évolutivité : +1 type d'action = +1 table CTI
⚠️  +1 JOIN par action à exécuter (négligeable, max 10 actions/rule)
```

---

## 5. Hiérarchie des FactSources — vue arborescente

```mermaid
graph TD
    MPL[MessageProcessingLogs<br/>cardinality=_ONE<br/>RACINE]

    MPL -->|embedded| IA[IntegrationArtifact<br/>_ONE<br/>parentKeyField=NULL]
    MPL -->|FK MessageGuid| EI[ErrorInformation<br/>_ONE<br/>1:0..1]
    MPL -->|FK MessageGuid| AT[Attachments<br/>_MANY]
    MPL -->|FK MessageGuid| CH[CustomHeaderProperties<br/>_MANY]
    MPL -->|FK MessageGuid| RUN[Runs<br/>_MANY]
    MPL -->|FK MessageGuid| AA[AdapterAttributes<br/>_MANY]

    style MPL fill:#fff3cd,stroke:#856404,stroke-width:3px
    style IA fill:#d4edda
    style EI fill:#d4edda
    style AT fill:#cce5ff
    style CH fill:#cce5ff
    style RUN fill:#cce5ff
    style AA fill:#cce5ff
```

**Légende** :
- 🟡 Racine MPL (point d'entrée du chargement CAP)
- 🟢 Sources `_ONE` (accès plat, pas de TRAVERSAL)
- 🔵 Sources `_MANY` (nécessitent un TRAVERSAL pour évaluer)

**Note** : la hiérarchie `FactSources` peut avoir plusieurs niveaux
(ex: `MessageProcessingLogRunSteps` enfant de `MessageProcessingLogRuns`).
Le nesting TRAVERSAL est autorisé sans limite arbitraire, à condition que
chaque TRAVERSAL imbriqué pointe vers une source hiérarchiquement enfant
du TRAVERSAL ancêtre (invariant H13 reformulé).

---

## 6. Vue physique compacte — toutes les tables

```mermaid
graph LR
    subgraph CATALOGUE[Catalogue]
        FS[FactSources]
        FF[FactFields]
    end

    subgraph DEFINITION[Definition de regle]
        R[Rules]
        CN[ConditionNodes<br/>STI complet]
        CV[ConditionValues<br/>aspect TypedValue]
    end

    subgraph ACTIONS[Actions]
        RA[RuleActions]
        TA[TagActions]
        NA[NotifyActions]
        FA[FilterActions]
        EA[EnrichActions<br/>aspect TypedValue]
    end

    FS -->|expose| FF
    FS -->|parentSource| FS

    R -->|owns| CN
    R -->|owns| RA
    CN -->|values| CV
    CN -->|parent/children| CN
    CN -->|factField| FF
    CN -->|traversalSource| FS

    RA -->|tag 1:1| TA
    RA -->|notify 1:1| NA
    RA -->|filter 1:1| FA
    RA -->|enrich 1:1| EA
    EA -->|targetFactField| FF

    style FS fill:#fff3cd
    style FF fill:#fff3cd
    style R fill:#d1ecf1
    style CN fill:#d1ecf1
    style CV fill:#d1ecf1
    style RA fill:#f8d7da
    style TA fill:#f8d7da
    style NA fill:#f8d7da
    style FA fill:#f8d7da
    style EA fill:#f8d7da
```

---

## 7. Exemple visuel — arbre d'une règle composite

Reprend l'exemple §9 de `examples.md` : "MPL FAILED + flux non-test +
au moins 1 attachement XML > 50KB + sans header X-Skip-Alert".

```mermaid
graph TD
    n1["[n1] GROUP _AND<br/>(racine)"]
    n2["[n2] CONDITION<br/>MPL.Status _EQ FAILED"]
    n3["[n3] CONDITION<br/>IntegrationArtifact.Type _NE Test"]
    n4["[n4] TRAVERSAL _ANY<br/>traversalSource = Attachments"]
    n5["[n5] GROUP _AND"]
    n6["[n6] CONDITION<br/>Attachments.ContentType _EQ application/xml"]
    n7["[n7] CONDITION<br/>Attachments.PayloadSize _GT 51200"]
    n8["[n8] TRAVERSAL _NONE<br/>traversalSource = CustomHeaderProperties"]
    n9["[n9] CONDITION<br/>CustomHeaderProperties.Name _EQ X-Skip-Alert"]

    n1 -->|seq=0| n2
    n1 -->|seq=1| n3
    n1 -->|seq=2| n4
    n4 -->|seq=0| n5
    n5 -->|seq=0| n6
    n5 -->|seq=1| n7
    n1 -->|seq=3| n8
    n8 -->|seq=0| n9

    style n1 fill:#cce5ff,stroke:#004085,stroke-width:2px
    style n2 fill:#d4edda
    style n3 fill:#d4edda
    style n4 fill:#fff3cd,stroke:#856404,stroke-width:2px
    style n5 fill:#cce5ff
    style n6 fill:#d4edda
    style n7 fill:#d4edda
    style n8 fill:#fff3cd,stroke:#856404,stroke-width:2px
    style n9 fill:#d4edda
```

**Légende couleur** :
- 🔵 GROUP (combinateur logique)
- 🟢 CONDITION (feuille évaluable)
- 🟡 TRAVERSAL (itération sur collection)

---

## 8. Composants Java — architecture runtime

```mermaid
graph LR
    subgraph TRIGGER[Declenchement]
        EVT["Event MPL recu<br/>(REST/Kafka/scheduled)"]
    end

    subgraph SERVICE[Couche service Spring]
        EVAL[RuleEvaluationService]
    end

    subgraph LOAD[Chargement des regles]
        RL[RuleLoader]
        DB[(RULES_*<br/>HANA/PG)]
    end

    subgraph DATA[Chargement des donnees]
        CDA[CdsDataAdapter]
        SAP[(SAP IS<br/>OData ext.)]
    end

    subgraph BUILD[Construction Easy Rules]
        FB[FactsBuilder]
        RBF[RuleBuilderFactory]
        TE[TreeEvaluator]
        AD[ActionDispatcher]
    end

    subgraph ENGINE[Moteur]
        ER["Easy Rules<br/>org.jeasy:easy-rules-core"]
    end

    subgraph HANDLERS[Handlers d'actions]
        TH[TagHandler]
        NH[NotifyHandler<br/>-> Slack/Email/Teams]
        FH[FilterHandler]
        EH[EnrichHandler<br/>-> CDS UPDATE]
    end

    EVT --> EVAL
    EVAL --> RL
    RL --> DB
    EVAL --> CDA
    CDA --> SAP
    EVAL --> FB
    FB --> RBF
    RBF --> TE
    RBF --> AD
    RBF --> ER
    ER --> TE
    ER --> AD
    AD --> TH
    AD --> NH
    AD --> FH
    AD --> EH
```

---

## 9. Carte mentale — où vit chaque invariant

```mermaid
mindmap
  root((Invariants))
    DB enforced
      D1 NOT NULL strict
        12 colonnes
      D2 UNIQUE racine
        partial index
      D3 UNIQUE 1:1 CTI
        4 sous-actions
      D4 UNIQUE Rules.name
      D5 UNIQUE siblings
        parent + sequence
      D6 priority > 0
      D7 sequence >= 0
        4 tables
      D8 color regex
      D9 1 colonne *Value
        2 tables
    Handler Java
      Cohérence intra-node
        H1 GROUP
        H2 CONDITION
        H3 TRAVERSAL
      Cohérence cross-table
        H4 op vs values count
        H5 valueType vs *Value
        H8 type vs sous-table
      Acyclicité
        H6 ConditionNodes
        H14 FactSources
      Cohérence rule_ID
        H7 chaîne parent
      Règles TRAVERSAL
        H9 cardinality MANY
        H10 same source
        H11 MANY in TRAV
        H12 ONE not in TRAV
        H13 imbrication hiérarchique cohérente
      Cohérence racine
        H15 expandPath cohérent
    Boot check
      B1 source dans CSN
      B2 expandPath valide
      B3 field dans CSN
```

---

## 10. Récap : ce que chaque diagramme montre

| Diagramme | Réponse à la question                                          |
| --------- | -------------------------------------------------------------- |
| §1 Sequence | "Que se passe-t-il quand un MPL arrive ?"                    |
| §2 Flowchart | "Comment évalue-t-on récursivement l'arbre ?"               |
| §3 State machine | "Quel est le cycle de vie d'une rule ?"                 |
| §4 STI vs CTI | "Pourquoi ces choix d'héritage ?"                          |
| §5 Hiérarchie sources | "Comment les sources MPL sont-elles organisées ?" |
| §6 Vue physique compacte | "Quelle est la structure globale du schéma ?"  |
| §7 Arbre composite | "À quoi ressemble une rule complexe ?"               |
| §8 Composants Java | "Quels sont les composants à coder ?"                |
| §9 Mind map invariants | "Quel invariant vit où (DB / handler / boot) ?"  |
