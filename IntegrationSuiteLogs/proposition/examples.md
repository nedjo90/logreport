# Exemples exhaustifs — Rules Engine MPL

> Catalogue d'exemples couvrant **toutes** les combinaisons supportées par le
> modèle proposé (cf. `architecture.md`). Pour chaque exemple : énoncé métier,
> pseudo-DSL, tables peuplées (avec IDs courts pour la lisibilité), arbre
> visuel et résultat d'évaluation pour un MPL d'exemple.

---

## 0. Données de référence (catalogue pré-supposé)

Tous les exemples utilisent ce catalogue. À créer **une fois** via OData
(les IDs sont des UUID en vrai ; affichés courts ici pour lisibilité).

### `FactSources`

| name                                       | cardinality | parentSource           | parentKeyField | expandPath                |
| ------------------------------------------ | ----------- | ---------------------- | -------------- | ------------------------- |
| `MessageProcessingLogs`                    | `_ONE`      | NULL                   | NULL           | NULL (racine)             |
| `IntegrationArtifact`                      | `_ONE`      | `MessageProcessingLogs`| NULL (embedded)| `integrationArtifact`     |
| `MessageProcessingLogErrorInformations`    | `_ONE`      | `MessageProcessingLogs`| `MessageGuid`  | `errorInformation`        |
| `MessageProcessingLogAttachments`          | `_MANY`     | `MessageProcessingLogs`| `MessageGuid`  | `attachments`             |
| `MessageProcessingLogCustomHeaderProperties`| `_MANY`    | `MessageProcessingLogs`| `MessageGuid`  | `customHeaderProperties`  |
| `MessageProcessingLogRuns`                 | `_MANY`     | `MessageProcessingLogs`| `MessageGuid`  | `runs`                    |
| `MessageProcessingLogAdapterAttributes`    | `_MANY`     | `MessageProcessingLogs`| `MessageGuid`  | `adapterAttributes`       |

### `FactFields` (extrait — à compléter selon besoin)

| source.name                                | field                  | valueType    | label                    |
| ------------------------------------------ | ---------------------- | ------------ | ------------------------ |
| `MessageProcessingLogs`                    | `Status`               | `_STRING`    | Statut                   |
| `MessageProcessingLogs`                    | `Sender`               | `_STRING`    | Émetteur                 |
| `MessageProcessingLogs`                    | `Receiver`             | `_STRING`    | Destinataire             |
| `MessageProcessingLogs`                    | `IntegrationFlowName`  | `_STRING`    | Nom du flux              |
| `MessageProcessingLogs`                    | `LogLevel`             | `_STRING`    | Niveau de log            |
| `MessageProcessingLogs`                    | `LogStart`             | `_TIMESTAMP` | Début                    |
| `MessageProcessingLogs`                    | `LogEnd`               | `_TIMESTAMP` | Fin                      |
| `MessageProcessingLogs`                    | `CustomStatus`         | `_STRING`    | Statut custom            |
| `IntegrationArtifact`                      | `Name`                 | `_STRING`    | Nom de l'artefact        |
| `IntegrationArtifact`                      | `Type`                 | `_STRING`    | Type artefact            |
| `MessageProcessingLogErrorInformations`    | `Type`                 | `_STRING`    | Type d'erreur            |
| `MessageProcessingLogErrorInformations`    | `LastErrorModelStepId` | `_STRING`    | Étape en erreur          |
| `MessageProcessingLogAttachments`          | `Name`                 | `_STRING`    | Nom pièce jointe         |
| `MessageProcessingLogAttachments`          | `ContentType`          | `_STRING`    | Type MIME                |
| `MessageProcessingLogAttachments`          | `PayloadSize`          | `_INTEGER`   | Taille (bytes)           |
| `MessageProcessingLogCustomHeaderProperties`| `Name`                | `_STRING`    | Nom du header            |
| `MessageProcessingLogCustomHeaderProperties`| `Value`               | `_STRING`    | Valeur du header         |

### MPL d'exemple (servira aux évaluations)

```yaml
MessageGuid: "abc-123"
Status: "FAILED"
Sender: "S4"
Receiver: "Salesforce"
IntegrationFlowName: "Order_Sync"
LogLevel: "ERROR"
CustomStatus: "RetryScheduled"
LogStart: "2026-04-17T08:00:00Z"
LogEnd:   "2026-04-17T08:00:42Z"

IntegrationArtifact:
  Id: "iflow-42"
  Name: "OrderSync"
  Type: "IntegrationFlow"

ErrorInformation:
  Type: "MessagingException"
  LastErrorModelStepId: "step-5"

Attachments:
  - { Name: "request.xml",   ContentType: "application/xml", PayloadSize: 12000 }
  - { Name: "payload.json",  ContentType: "application/json", PayloadSize: 8500 }
  - { Name: "stacktrace.log",ContentType: "text/plain",       PayloadSize: 4200 }

CustomHeaderProperties:
  - { Name: "X-Tenant",      Value: "ACME" }
  - { Name: "X-Correlation", Value: "corr-789" }
```

---

## 1. Conditions atomiques

### 1.1 EQ — Égalité simple

**Énoncé** : "Le MPL a `Status = 'FAILED'`"

**Pseudo-DSL** :
```
CONDITION (MessageProcessingLogs, Status) _EQ "FAILED"
```

**Tables peuplées** :

`Rules` :
| ID | name           | priority | status    |
|----|----------------|----------|-----------|
| r1 | EX-1.1-Failed  | 100      | `_ACTIVE` |

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type         | factField_source        | factField_field | operator |
|----|---------|-----------|----------|--------------|-------------------------|-----------------|----------|
| n1 | r1      | NULL      | 0        | `_CONDITION` | `MessageProcessingLogs` | `Status`        | `_EQ`    |

`ConditionValues` :
| ID | node_ID | sequence | stringValue |
|----|---------|----------|-------------|
| v1 | n1      | 0        | `FAILED`    |

**Arbre** :
```
└─ [n1] CONDITION (MPL.Status _EQ "FAILED")
```

**Évaluation pour MPL d'exemple** : `Status = "FAILED"` → ✅ matche.

> Note : la racine est ici un `_CONDITION` (pas un `_GROUP`). C'est valide
> pour une règle à un seul prédicat. La racine est définie par
> `parent_ID IS NULL`, pas par le `type`.

---

### 1.2 GT — Comparaison numérique

**Énoncé** : "MPL traité en plus de 30 secondes"

**Pseudo-DSL** :
```
CONDITION (MessageProcessingLogs, LogEnd - LogStart) _GT 30
```

⚠️ **Pas supporté tel quel** : le modèle n'évalue pas d'expression dérivée.
Il faudrait un `FactField` calculé `Duration` (à exposer côté Java + ajouter
au catalogue). Au MVP : utiliser un field directement comparable.

**Reformulation** : "MPL terminé après 2026-04-17T08:00:30Z"

```
CONDITION (MessageProcessingLogs, LogEnd) _GT "2026-04-17T08:00:30Z"
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | type         | factField_source        | factField_field | operator |
|----|---------|-----------|--------------|-------------------------|-----------------|----------|
| n1 | r2      | NULL      | `_CONDITION` | `MessageProcessingLogs` | `LogEnd`        | `_GT`    |

`ConditionValues` :
| ID | node_ID | timestampValue           |
|----|---------|--------------------------|
| v1 | n1      | `2026-04-17T08:00:30Z`   |

**Évaluation** : `LogEnd = "08:00:42Z"` > `08:00:30Z` → ✅ matche.

---

### 1.3 CONTAINS — Sous-chaîne

**Énoncé** : "Nom de flux contient 'Order'"

```
CONDITION (MessageProcessingLogs, IntegrationFlowName) _CONTAINS "Order"
```

`ConditionValues` :
| ID | node_ID | stringValue |
|----|---------|-------------|
| v1 | n1      | `Order`     |

**Évaluation** : `"Order_Sync".contains("Order")` → ✅.

---

### 1.4 IN — Liste de valeurs

**Énoncé** : "Status est `FAILED` ou `ESCALATED` ou `RETRY`"

```
CONDITION (MessageProcessingLogs, Status) _IN ["FAILED", "ESCALATED", "RETRY"]
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | type         | factField_source        | factField_field | operator |
|----|---------|-----------|--------------|-------------------------|-----------------|----------|
| n1 | r4      | NULL      | `_CONDITION` | `MessageProcessingLogs` | `Status`        | `_IN`    |

`ConditionValues` (3 lignes ordonnées) :
| ID | node_ID | sequence | stringValue   |
|----|---------|----------|---------------|
| v1 | n1      | 0        | `FAILED`      |
| v2 | n1      | 1        | `ESCALATED`   |
| v3 | n1      | 2        | `RETRY`       |

**Évaluation** : `"FAILED" ∈ {...}` → ✅.

---

### 1.5 BETWEEN — Bornes

**Énoncé** : "Pièce jointe entre 1 KB et 10 KB"

```
CONDITION (MessageProcessingLogAttachments, PayloadSize) _BETWEEN 1024 AND 10240
```

`ConditionValues` (2 lignes : low @ seq 0, high @ seq 1) :
| ID | node_ID | sequence | integerValue |
|----|---------|----------|--------------|
| v1 | n1      | 0        | 1024         |
| v2 | n1      | 1        | 10240        |

> ⚠️ Cette condition seule **ne peut pas être la racine** d'une règle :
> `factField.source.cardinality = _MANY` ⇒ doit être à l'intérieur d'un
> `_TRAVERSAL` (invariant H11). Voir §4.2 pour l'usage correct.

---

### 1.6 IS_NULL — Champ absent (et sémantique 1:0..1)

**Énoncé** : "MPL sans erreur (`ErrorInformation` absente OU son `Type` est NULL)"

```
CONDITION (MessageProcessingLogErrorInformations, Type) _IS_NULL
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | type         | factField_source                          | factField_field | operator     |
|----|---------|-----------|--------------|-------------------------------------------|-----------------|--------------|
| n1 | r6      | NULL      | `_CONDITION` | `MessageProcessingLogErrorInformations`   | `Type`          | `_IS_NULL`   |

`ConditionValues` : **aucune ligne** (opérateur 0-aire).

**Évaluation** :
- Si MPL réussi (`ErrorInformation` absente) → matche ✅
- Si MPL en erreur mais `Type=NULL` → matche aussi ✅ (sémantique documentée
  dans `architecture.md` §8)
- Si MPL en erreur avec `Type="MessagingException"` (cas du MPL exemple) → ❌

> Pour distinguer les deux cas (absence vs NULL field), il faudrait un
> futur opérateur `_PARENT_EXISTS` / `_PARENT_NOT_EXISTS` (extension additive).

---

## 2. Combinaisons logiques

### 2.1 AND simple — Group à 2 conditions

**Énoncé** : "Status=FAILED ET LogLevel=ERROR"

```
GROUP _AND
  ├─ CONDITION (MPL, Status)   _EQ "FAILED"
  └─ CONDITION (MPL, LogLevel) _EQ "ERROR"
```

`Rules` :
| ID | name              | priority | status    |
|----|-------------------|----------|-----------|
| r7 | EX-2.1-FailedErr  | 50       | `_ACTIVE` |

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type         | combinator | factField_source        | factField_field | operator |
|----|---------|-----------|----------|--------------|------------|-------------------------|-----------------|----------|
| n1 | r7      | NULL      | 0        | `_GROUP`     | `_AND`     | NULL                    | NULL            | NULL     |
| n2 | r7      | n1        | 0        | `_CONDITION` | NULL       | `MessageProcessingLogs` | `Status`        | `_EQ`    |
| n3 | r7      | n1        | 1        | `_CONDITION` | NULL       | `MessageProcessingLogs` | `LogLevel`      | `_EQ`    |

`ConditionValues` :
| ID | node_ID | stringValue |
|----|---------|-------------|
| v2 | n2      | `FAILED`    |
| v3 | n3      | `ERROR`     |

**Arbre** :
```
└─ [n1] GROUP _AND
   ├─ [n2] CONDITION (MPL.Status _EQ "FAILED")
   └─ [n3] CONDITION (MPL.LogLevel _EQ "ERROR")
```

**Évaluation** : `true AND true` → ✅ matche.

---

### 2.2 OR simple

**Énoncé** : "Status=FAILED OU LogLevel=ERROR"

Identique à 2.1, juste `combinator = _OR`.

`ConditionNodes.combinator` pour `n1` = `_OR`.

**Évaluation** : `true OR true` → ✅.

---

### 2.3 (A AND B) OR C — imbrication

**Énoncé** : "(Status=FAILED ET Sender=S4) OU LogLevel=FATAL"

```
GROUP _OR
  ├─ GROUP _AND
  │   ├─ CONDITION (MPL, Status) _EQ "FAILED"
  │   └─ CONDITION (MPL, Sender) _EQ "S4"
  └─ CONDITION (MPL, LogLevel) _EQ "FATAL"
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type         | combinator | factField_source | factField_field | operator |
|----|---------|-----------|----------|--------------|------------|------------------|-----------------|----------|
| n1 | r9      | NULL      | 0        | `_GROUP`     | `_OR`      | —                | —               | —        |
| n2 | r9      | n1        | 0        | `_GROUP`     | `_AND`     | —                | —               | —        |
| n3 | r9      | n2        | 0        | `_CONDITION` | —          | MPL              | Status          | `_EQ`    |
| n4 | r9      | n2        | 1        | `_CONDITION` | —          | MPL              | Sender          | `_EQ`    |
| n5 | r9      | n1        | 1        | `_CONDITION` | —          | MPL              | LogLevel        | `_EQ`    |

`ConditionValues` :
| ID | node_ID | stringValue |
|----|---------|-------------|
| v3 | n3      | FAILED      |
| v4 | n4      | S4          |
| v5 | n5      | FATAL       |

**Arbre** :
```
└─ [n1] GROUP _OR
   ├─ [n2] GROUP _AND
   │   ├─ [n3] CONDITION (MPL.Status _EQ "FAILED")
   │   └─ [n4] CONDITION (MPL.Sender _EQ "S4")
   └─ [n5] CONDITION (MPL.LogLevel _EQ "FATAL")
```

**Évaluation MPL exemple** : `(true AND true) OR false` = `true OR false` → ✅.

---

### 2.4 NOT — via NE / IS_NOT_NULL

Le modèle n'a **pas** de `NOT` explicite. Pour exprimer la négation :
- `_EQ` X → utiliser `_NE` X
- `_IN` [...] → utiliser `_NOT_IN`
- `_BETWEEN` → utiliser `_NOT_BETWEEN`
- `_IS_NULL` → utiliser `_IS_NOT_NULL`
- `_CONTAINS` → pas d'inverse direct ; reformuler avec `_NOT_IN` sur set fini, ou exposer un opérateur futur

**Énoncé** : "MPL avec une erreur connue (`ErrorInformation.Type` non NULL)"

```
CONDITION (MessageProcessingLogErrorInformations, Type) _IS_NOT_NULL
```

**Évaluation MPL exemple** : `Type="MessagingException"` → ✅.

---

## 3. Associations 1:1 plates (sans TRAVERSAL)

### 3.1 IntegrationArtifact (embedded)

**Énoncé** : "Le flux d'intégration s'appelle 'OrderSync'"

```
CONDITION (IntegrationArtifact, Name) _EQ "OrderSync"
```

`ConditionNodes` :
| ID | rule_ID | type         | factField_source       | factField_field | operator |
|----|---------|--------------|------------------------|-----------------|----------|
| n1 | r11     | `_CONDITION` | `IntegrationArtifact`  | `Name`          | `_EQ`    |

> Pas besoin de TRAVERSAL : `IntegrationArtifact.cardinality = _ONE`.
> L'évaluateur joint directement via `expandPath = "integrationArtifact"`.

**Évaluation** : `IntegrationArtifact.Name = "OrderSync"` → ✅.

---

### 3.2 ErrorInformation (1:0..1, peut être absente)

**Énoncé** : "Erreur de type 'MessagingException'"

```
CONDITION (MessageProcessingLogErrorInformations, Type) _EQ "MessagingException"
```

**Évaluation** :
- MPL en erreur avec `Type="MessagingException"` → ✅
- MPL réussi (pas d'`ErrorInformation`) → ❌ (court-circuit, cf. §8 architecture)

---

## 4. TRAVERSAL — itération sur collections 1:n

### 4.1 TRAVERSAL ANY — au moins un élément

**Énoncé** : "Au moins un attachement de type JSON"

```
TRAVERSAL ANY MessageProcessingLogAttachments
  └─ CONDITION (Attachments, ContentType) _EQ "application/json"
```

`Rules` :
| ID  | name             | priority | status    |
|-----|------------------|----------|-----------|
| r13 | EX-4.1-AnyJson   | 100      | `_ACTIVE` |

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type          | factField_source                   | factField_field | operator | traversalSource                      | quantifier |
|----|---------|-----------|----------|---------------|------------------------------------|-----------------|----------|--------------------------------------|------------|
| n1 | r13     | NULL      | 0        | `_TRAVERSAL`  | —                                  | —               | —        | `MessageProcessingLogAttachments`    | `_ANY`     |
| n2 | r13     | n1        | 0        | `_CONDITION`  | `MessageProcessingLogAttachments`  | `ContentType`   | `_EQ`    | —                                    | —          |

`ConditionValues` :
| ID | node_ID | stringValue          |
|----|---------|----------------------|
| v2 | n2      | `application/json`   |

**Arbre** :
```
└─ [n1] TRAVERSAL _ANY (Attachments)
   └─ [n2] CONDITION (Attachments.ContentType _EQ "application/json")
```

**Évaluation** : pour chaque attachement de l'exemple :
- `request.xml`   → ❌
- `payload.json`  → ✅
- `stacktrace.log`→ ❌

`_ANY` = au moins un ✅ → matche **globalement**.

---

### 4.2 TRAVERSAL ALL — tous les éléments

**Énoncé** : "Toutes les pièces jointes font moins de 100 KB"

```
TRAVERSAL ALL MessageProcessingLogAttachments
  └─ CONDITION (Attachments, PayloadSize) _LT 102400
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | type          | factField_source                  | factField_field | operator | traversalSource                  | quantifier |
|----|---------|-----------|---------------|-----------------------------------|-----------------|----------|----------------------------------|------------|
| n1 | r14     | NULL      | `_TRAVERSAL`  | —                                 | —               | —        | `MessageProcessingLogAttachments`| `_ALL`     |
| n2 | r14     | n1        | `_CONDITION`  | `MessageProcessingLogAttachments` | `PayloadSize`   | `_LT`    | —                                | —          |

`ConditionValues` :
| ID | node_ID | integerValue |
|----|---------|--------------|
| v2 | n2      | 102400       |

**Évaluation** : 12000 < 102400 ✅, 8500 < 102400 ✅, 4200 < 102400 ✅ → tous ✅
→ `_ALL` matche.

---

### 4.3 TRAVERSAL NONE — aucun élément

**Énoncé** : "Aucun attachement de type binaire"

```
TRAVERSAL NONE MessageProcessingLogAttachments
  └─ CONDITION (Attachments, ContentType) _CONTAINS "octet-stream"
```

`ConditionNodes.quantifier` = `_NONE`.

**Évaluation** : aucun attachement ne contient "octet-stream" dans son ContentType → `_NONE` ✅.

---

### 4.4 TRAVERSAL ANY avec sous-arbre composite

**Énoncé** : "Au moins une pièce jointe XML de plus de 10 KB"

```
TRAVERSAL ANY MessageProcessingLogAttachments
  └─ GROUP _AND
     ├─ CONDITION (Attachments, ContentType) _EQ "application/xml"
     └─ CONDITION (Attachments, PayloadSize) _GT 10240
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type          | combinator | factField_source                  | factField_field | operator | traversalSource                  | quantifier |
|----|---------|-----------|----------|---------------|------------|-----------------------------------|-----------------|----------|----------------------------------|------------|
| n1 | r16     | NULL      | 0        | `_TRAVERSAL`  | —          | —                                 | —               | —        | `MessageProcessingLogAttachments`| `_ANY`     |
| n2 | r16     | n1        | 0        | `_GROUP`      | `_AND`     | —                                 | —               | —        | —                                | —          |
| n3 | r16     | n2        | 0        | `_CONDITION`  | —          | `MessageProcessingLogAttachments` | `ContentType`   | `_EQ`    | —                                | —          |
| n4 | r16     | n2        | 1        | `_CONDITION`  | —          | `MessageProcessingLogAttachments` | `PayloadSize`   | `_GT`    | —                                | —          |

`ConditionValues` :
| ID | node_ID | stringValue       | integerValue |
|----|---------|-------------------|--------------|
| v3 | n3      | `application/xml` | NULL         |
| v4 | n4      | NULL              | 10240        |

**Arbre** :
```
└─ [n1] TRAVERSAL _ANY (Attachments)
   └─ [n2] GROUP _AND
      ├─ [n3] CONDITION (Attachments.ContentType _EQ "application/xml")
      └─ [n4] CONDITION (Attachments.PayloadSize _GT 10240)
```

**Évaluation** :
- `request.xml`    : XML ✅, 12000 > 10240 ✅ → matche
- `payload.json`   : XML ❌ → skip
- `stacktrace.log` : XML ❌ → skip

`_ANY` : au moins un matche → ✅.

---

### 4.5 Convention "default AND" dans TRAVERSAL avec plusieurs children

**Énoncé** : "Au moins un header avec `Name=X-Tenant` ET `Value=ACME`"

```
TRAVERSAL ANY CustomHeaderProperties
  ├─ CONDITION (CustomHeaderProperties, Name)  _EQ "X-Tenant"
  └─ CONDITION (CustomHeaderProperties, Value) _EQ "ACME"
```

> ⚠️ **Convention** : si un TRAVERSAL a directement plusieurs children
> (sans GROUP intermédiaire), ils sont implicitement combinés en `_AND`
> par élément (cf. `architecture.md` §10 / pseudo-code TreeEvaluator).
>
> Pour combiner en `_OR`, **encapsuler** les children dans un GROUP `_OR`
> explicite (comme en 4.4 mais avec `_OR`).

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type          | factField_source                            | factField_field | operator | traversalSource                            | quantifier |
|----|---------|-----------|----------|---------------|---------------------------------------------|-----------------|----------|--------------------------------------------|------------|
| n1 | r17     | NULL      | 0        | `_TRAVERSAL`  | —                                           | —               | —        | `MessageProcessingLogCustomHeaderProperties`| `_ANY`     |
| n2 | r17     | n1        | 0        | `_CONDITION`  | `MessageProcessingLogCustomHeaderProperties`| `Name`          | `_EQ`    | —                                          | —          |
| n3 | r17     | n1        | 1        | `_CONDITION`  | `MessageProcessingLogCustomHeaderProperties`| `Value`         | `_EQ`    | —                                          | —          |

**Évaluation** :
- header `X-Tenant` : Name ✅, Value ✅ → matche (les 2 conditions sur **le même élément**)
- header `X-Correlation` : Name ❌ → skip

`_ANY` ✅.

---

## 5. Combinaisons MPL + TRAVERSAL

### 5.1 Condition MPL ET TRAVERSAL ANY

**Énoncé** : "Status=FAILED ET au moins un attachement contient 'payload' dans le nom"

```
GROUP _AND
  ├─ CONDITION (MPL, Status) _EQ "FAILED"
  └─ TRAVERSAL ANY Attachments
     └─ CONDITION (Attachments, Name) _CONTAINS "payload"
```

`ConditionNodes` :
| ID | rule_ID | parent_ID | sequence | type          | combinator | factField_source                  | factField_field | operator    | traversalSource                  | quantifier |
|----|---------|-----------|----------|---------------|------------|-----------------------------------|-----------------|-------------|----------------------------------|------------|
| n1 | r18     | NULL      | 0        | `_GROUP`      | `_AND`     | —                                 | —               | —           | —                                | —          |
| n2 | r18     | n1        | 0        | `_CONDITION`  | —          | `MessageProcessingLogs`           | `Status`        | `_EQ`       | —                                | —          |
| n3 | r18     | n1        | 1        | `_TRAVERSAL`  | —          | —                                 | —               | —           | `MessageProcessingLogAttachments`| `_ANY`     |
| n4 | r18     | n3        | 0        | `_CONDITION`  | —          | `MessageProcessingLogAttachments` | `Name`          | `_CONTAINS` | —                                | —          |

`ConditionValues` :
| ID | node_ID | stringValue |
|----|---------|-------------|
| v2 | n2      | FAILED      |
| v4 | n4      | payload     |

**Arbre** :
```
└─ [n1] GROUP _AND
   ├─ [n2] CONDITION (MPL.Status _EQ "FAILED")
   └─ [n3] TRAVERSAL _ANY (Attachments)
      └─ [n4] CONDITION (Attachments.Name _CONTAINS "payload")
```

**Évaluation** : Status=FAILED ✅ ; `payload.json` contient "payload" ✅ → ✅.

---

### 5.2 Plusieurs TRAVERSAL frères

**Énoncé** : "Au moins un attachement JSON ET aucun header `X-Debug`"

```
GROUP _AND
  ├─ TRAVERSAL _ANY Attachments
  │  └─ CONDITION (Attachments, ContentType) _EQ "application/json"
  └─ TRAVERSAL _NONE CustomHeaderProperties
     └─ CONDITION (CustomHeaderProperties, Name) _EQ "X-Debug"
```

> 2 TRAVERSAL **frères** dans le même GROUP : autorisé (max 5 par règle).
> Ce qui est interdit (H13) c'est un TRAVERSAL **descendant** d'un autre.

**Évaluation** :
- ANY Attachments / json → ✅ (`payload.json`)
- NONE Headers / X-Debug → ✅ (aucun match)

`_AND` ✅.

---

## 6. Actions

### 6.1 TAG — apposer un libellé

`Rules` :
| ID  | name              | priority | status    |
|-----|-------------------|----------|-----------|
| r20 | EX-6.1-CritTag    | 10       | `_ACTIVE` |

(condition supposée : MPL.Status=FAILED)

`RuleActions` :
| ID | rule_ID | type   | sequence | enabled |
|----|---------|--------|----------|---------|
| a1 | r20     | `_TAG` | 0        | TRUE    |

`TagActions` :
| ID | action_ID | tag         | color     |
|----|-----------|-------------|-----------|
| t1 | a1        | `critical`  | `#FF0000` |

**Effet runtime** : si la rule matche, le MPL est tagué `critical` (rouge).

---

### 6.2 NOTIFY — envoyer une notification

`RuleActions` :
| ID | rule_ID | type      | sequence | enabled |
|----|---------|-----------|----------|---------|
| a2 | r20     | `_NOTIFY` | 1        | TRUE    |

`NotifyActions` :
| ID | action_ID | channel | target    | subject                | template                        | minimumSeverity |
|----|-----------|---------|-----------|------------------------|---------------------------------|-----------------|
| n1 | a2        | `SLACK` | `#alerts` | `Critical MPL detected`| `MPL {{MessageGuid}} en échec` | `ERROR`         |

**Effet runtime** : envoi Slack sur `#alerts` avec template interpolé.

> Le `template` est cap dur à 5000 chars (pas de `LargeString`). Pour des
> contenus plus longs, exposer un service template externe — pas dans le
> scope DB.

---

### 6.3 FILTER — inclure/exclure d'une vue

`RuleActions` :
| ID | rule_ID | type      | sequence | enabled |
|----|---------|-----------|----------|---------|
| a3 | r20     | `_FILTER` | 2        | TRUE    |

`FilterActions` :
| ID | action_ID | behaviour |
|----|-----------|-----------|
| f1 | a3        | `EXCLUDE` |

**Effet runtime** : le MPL est exclu d'une vue filtrée
(ex: dashboard "MPL réussis seulement").

---

### 6.4 ENRICH — écrire une valeur sur un field cible

`RuleActions` :
| ID | rule_ID | type      | sequence | enabled |
|----|---------|-----------|----------|---------|
| a4 | r20     | `_ENRICH` | 3        | TRUE    |

`EnrichActions` :
| ID | action_ID | targetFactField_source   | targetFactField_field | stringValue            |
|----|-----------|--------------------------|-----------------------|------------------------|
| e1 | a4        | `MessageProcessingLogs`  | `CustomStatus`        | `RequiresInvestigation`|

**Effet runtime** : `MPL.CustomStatus = "RequiresInvestigation"`.

> ⚠️ **Statique au MVP** : la valeur est littérale. Pas de bind d'élément
> issu d'un TRAVERSAL (ex: "le nom du premier attachement matché").
> Extension future via pattern `FIND ... USE`.

---

### 6.5 Plusieurs actions ordonnées

Les actions sont exécutées dans l'ordre `sequence` ASC, **une fois** que
la condition de la rule a matché.

Exemple : sur match → `TAG` puis `NOTIFY` puis `ENRICH` :

| RuleActions.ID | type      | sequence | enabled |
|----------------|-----------|----------|---------|
| a1             | `_TAG`    | 0        | TRUE    |
| a2             | `_NOTIFY` | 1        | TRUE    |
| a4             | `_ENRICH` | 2        | TRUE    |
| a5             | `_NOTIFY` | 3        | **FALSE** ← skipée |

L'action désactivée (`enabled=FALSE`) reste en DB mais n'est pas exécutée.
Permet de "muter" temporairement sans suppression.

---

## 7. Cas limites et cycle de vie

### 7.1 Rule en `_DRAFT` — non chargée

`RuleLoader` exécute `WHERE status = '_ACTIVE'`. Une rule en `_DRAFT` ou
`_INACTIVE` est en DB mais ignorée par Easy Rules. Sert pour préparer une
rule sans l'activer.

### 7.2 Rule avec priority — ordre d'évaluation

| ID  | name      | priority |
|-----|-----------|----------|
| r-A | High prio | 1        |
| r-B | Mid prio  | 50       |
| r-C | Low prio  | 100      |

Easy Rules les évalue **dans cet ordre** (ASC). Utile pour :
- enchaînement (la rule prio 1 enrichit, la rule prio 50 lit la valeur enrichie)
- rule "court-circuit" (prio 1 = filter EXCLUDE → on n'évalue plus rien d'autre,
  selon configuration de l'engine)

### 7.3 Action désactivée

Voir 6.5 — `enabled=FALSE` skip à l'exécution sans suppression.

### 7.4 Renommage d'un FactField

⚠️ **Bloqué par FK** : si un `ConditionNode.factField` ou un
`EnrichAction.targetFactField` pointe vers un `FactField`, on ne peut
**pas le supprimer** sans casser la rule (FK `ON DELETE RESTRICT`).

Procédure : créer le nouveau FactField, migrer les rules concernées,
supprimer l'ancien. À outiller côté admin.

---

## 8. Anti-patterns (interdits par invariants)

### 8.1 Cross-reference dans un TRAVERSAL — H10

❌ **Interdit** :
```
TRAVERSAL ANY Attachments
  └─ GROUP _AND
     ├─ CONDITION (Attachments, Name) _CONTAINS "payload"
     └─ CONDITION (MPL, Status) _EQ "FAILED"   ← cross-ref vers la racine MPL
```

**Pourquoi** : la condition sur la racine MPL est constante pendant
l'itération. Modélisation équivalente **autorisée** :

✅ **À faire** :
```
GROUP _AND
  ├─ CONDITION (MPL, Status) _EQ "FAILED"
  └─ TRAVERSAL ANY Attachments
     └─ CONDITION (Attachments, Name) _CONTAINS "payload"
```

→ Sortir la condition MPL du TRAVERSAL. Aucune perte d'expressivité.

### 8.2 TRAVERSAL imbriqué incohérent avec la hiérarchie — H13

✅ **Le nesting TRAVERSAL est autorisé sans limite arbitraire de profondeur.**
Ce qui est interdit : un TRAVERSAL imbriqué dont le `traversalSource` n'est
pas hiérarchiquement enfant du TRAVERSAL ancêtre.

✅ **Autorisé** (cas MPL réel `Runs → RunSteps`) :
```
TRAVERSAL ANY MessageProcessingLogRuns
  └─ TRAVERSAL ANY MessageProcessingLogRunSteps
     └─ CONDITION (RunSteps, Status) _EQ "ERROR"
```
Cohérent car `MessageProcessingLogRunSteps.parentSource = MessageProcessingLogRuns`
(défini dans `FactSources`). L'évaluateur empile un contexte par TRAVERSAL,
chaque contexte imbriqué étant une collection accessible depuis le précédent.

❌ **Interdit** : nesting incohérent avec la hiérarchie `FactSources` :
```
TRAVERSAL ANY MessageProcessingLogRuns
  └─ TRAVERSAL ANY MessageProcessingLogAttachments  ← Attachments est enfant de MPL, pas de Runs
     └─ CONDITION (Attachments, Name) _EQ "x"
```

**Pourquoi** : à l'évaluation runtime, on est positionné sur **un Run**,
pas sur le MPL racine — `Attachments` n'y est pas accessible. L'invariant
H13 reformulé impose : `traversalSource.parentSource` doit matcher (en
remontant la chaîne) le `traversalSource` du TRAVERSAL ancêtre direct.

### 8.3 Deux racines pour une rule

❌ **Bloqué par DB** : `UNIQUE INDEX uk_conditionnodes_root` empêche
d'insérer 2 nodes avec `parent_ID IS NULL` pour la même `rule_ID`.

**Pourquoi** : une rule = **un seul prédicat** évalué pour décider si les
actions se déclenchent. Easy Rules attend un `Predicate<Facts>` unique par
rule, donc un point d'entrée unique pour `TreeEvaluator.evaluate(root, facts)`.

Si tu avais 2 racines, comment les combiner ? `AND` implicite ? `OR` implicite ?
Indéfini, ambigu. La contrainte force à expliciter la combinaison via un
`GROUP _AND` ou `_OR` racine qui contient les sous-arbres.

✅ **Pour combiner plusieurs sous-arbres**, créer un GROUP racine qui les contient :
```
└─ [n1] GROUP _AND  (racine, parent_ID IS NULL)
   ├─ [n2] sous-arbre A
   └─ [n3] sous-arbre B
```
n2 et n3 ont `parent_ID = n1`, pas NULL. Pas de violation de l'index.

### 8.4 Plusieurs colonnes `*Value` non-null sur ConditionValues — D9

❌ **Bloqué par CHECK constraint** :
```
INSERT INTO RULES_CONDITIONVALUES (ID, node_ID, stringValue, integerValue)
VALUES ('v1', 'n1', 'foo', 42);
-- ERROR: violates check constraint ck_conditionvalues_one_value
```

**Pourquoi** : une ligne `ConditionValues` représente **une valeur scalaire**
pour une condition. Le type est dicté par `node.factField.valueType`
(ex: `(MPL, Status)` → `_STRING` → la valeur va dans `stringValue`, et
seulement là).

Si plusieurs colonnes étaient renseignées simultanément (ex: `stringValue="42"`
**et** `integerValue=42`), `TreeEvaluator` ne saurait pas laquelle lire.
Le bug serait silencieux et les deux valeurs pourraient diverger après
édition (l'une mise à jour, l'autre oubliée).

Le `CHECK` garantit **matériellement en DB** ce que l'invariant H5 garantit
**logiquement** (cohérence avec `valueType`). Sans cette contrainte, le
typage SQL fort serait juste une suggestion qu'un bug applicatif pourrait
contourner silencieusement.

**Alternative envisagée puis rejetée** : une seule colonne `value VARCHAR`
contenant la valeur convertie en string. Inconvénients :
- Perd le typage SQL (impossible de comparer `>` natif sur des dates)
- Perd les checks DB (date invalide, integer overflow non détectés à l'insert)
- Force toutes les conversions au runtime Java (lent + erreurs latentes)

Le coût de 7 colonnes typées + 1 `CHECK` est le prix d'un schéma fortement typé.

### 8.5 Plusieurs sous-actions pour le même RuleActions — D3

❌ **Bloqué par UNIQUE** sur `action_ID` des sous-tables :
```
INSERT INTO RULES_TAGACTIONS (ID, action_ID, tag) VALUES ('t1', 'a1', 'foo');
INSERT INTO RULES_TAGACTIONS (ID, action_ID, tag) VALUES ('t2', 'a1', 'bar');
-- ERROR: violates unique constraint uk_tagactions_action
```

### 8.6 Déplacer un sous-arbre vers une autre rule — autorisé

✅ **Autorisé** via un handler dédié `moveSubtree(nodeId, targetRuleId, targetParentId)`.

Le seul invariant à respecter (H7) est : "tous les nodes liés via la
chaîne `parent` partagent le même `rule_ID`". Le handler doit, dans une
**transaction atomique** :

1. Détacher le sous-arbre (mise à jour du `parent_ID`)
2. Mettre à jour `rule_ID` sur **tous les descendants** du sous-arbre
   (pas juste sa racine — sinon H7 violé)
3. Rattacher au nouveau parent (`parent_ID = targetParentId`)
4. Vérifier qu'aucun cycle n'a été introduit (H6)
5. Vérifier que la rule cible respecte toujours D2 (une seule racine
   `parent_ID IS NULL`)

**Alternative plus simple si pas critique** : dupliquer + supprimer.
Coût équivalent en DB, mais sans risque d'état transitoire incohérent
en cas d'échec en cours de transaction.

> Cette opération n'est pas exposée par défaut dans l'API OData CRUD ;
> à ajouter comme action OData explicite si le besoin métier émerge.

---

## 9. Exemple complet de bout en bout

### Énoncé

> "Pour chaque MPL en échec sur le flux de production avec au moins une
> pièce jointe XML de plus de 50 KB et SANS header `X-Skip-Alert`, on tague
> 'critical-large-payload', on notifie Slack #ops avec sévérité ERROR,
> on enrichit `CustomStatus` avec 'NeedsManualReview'. Priorité haute (5).
> En revanche, on ne déclenche pas si le flux est de type 'Test'."

### Rules

| ID  | name                       | description                                       | priority | status    |
|-----|----------------------------|---------------------------------------------------|----------|-----------|
| r99 | EX-9-Critical-Large-Prod   | Critical large payload on prod, alert + enrich    | 5        | `_ACTIVE` |

### ConditionNodes (arbre complet)

| ID  | rule | parent | seq | type          | combinator | factField_source                            | factField_field    | operator    | traversalSource                            | quantifier |
|-----|------|--------|-----|---------------|------------|---------------------------------------------|--------------------|-------------|--------------------------------------------|------------|
| n1  | r99  | NULL   | 0   | `_GROUP`      | `_AND`     | —                                           | —                  | —           | —                                          | —          |
| n2  | r99  | n1     | 0   | `_CONDITION`  | —          | `MessageProcessingLogs`                     | `Status`           | `_EQ`       | —                                          | —          |
| n3  | r99  | n1     | 1   | `_CONDITION`  | —          | `IntegrationArtifact`                       | `Type`             | `_NE`       | —                                          | —          |
| n4  | r99  | n1     | 2   | `_TRAVERSAL`  | —          | —                                           | —                  | —           | `MessageProcessingLogAttachments`          | `_ANY`     |
| n5  | r99  | n4     | 0   | `_GROUP`      | `_AND`     | —                                           | —                  | —           | —                                          | —          |
| n6  | r99  | n5     | 0   | `_CONDITION`  | —          | `MessageProcessingLogAttachments`           | `ContentType`      | `_EQ`       | —                                          | —          |
| n7  | r99  | n5     | 1   | `_CONDITION`  | —          | `MessageProcessingLogAttachments`           | `PayloadSize`      | `_GT`       | —                                          | —          |
| n8  | r99  | n1     | 3   | `_TRAVERSAL`  | —          | —                                           | —                  | —           | `MessageProcessingLogCustomHeaderProperties`| `_NONE`    |
| n9  | r99  | n8     | 0   | `_CONDITION`  | —          | `MessageProcessingLogCustomHeaderProperties`| `Name`             | `_EQ`       | —                                          | —          |

### ConditionValues

| ID  | node | sequence | stringValue       | integerValue |
|-----|------|----------|-------------------|--------------|
| v2  | n2   | 0        | `FAILED`          | NULL         |
| v3  | n3   | 0        | `Test`            | NULL         |
| v6  | n6   | 0        | `application/xml` | NULL         |
| v7  | n7   | 0        | NULL              | 51200        |
| v9  | n9   | 0        | `X-Skip-Alert`    | NULL         |

### Arbre visuel

```
└─ [n1] GROUP _AND
   ├─ [n2] CONDITION (MPL.Status _EQ "FAILED")
   ├─ [n3] CONDITION (IntegrationArtifact.Type _NE "Test")
   ├─ [n4] TRAVERSAL _ANY (Attachments)
   │   └─ [n5] GROUP _AND
   │       ├─ [n6] CONDITION (Attachments.ContentType _EQ "application/xml")
   │       └─ [n7] CONDITION (Attachments.PayloadSize _GT 51200)
   └─ [n8] TRAVERSAL _NONE (CustomHeaderProperties)
       └─ [n9] CONDITION (CustomHeaderProperties.Name _EQ "X-Skip-Alert")
```

### RuleActions + sous-tables

`RuleActions` :
| ID  | rule | type      | sequence | enabled |
|-----|------|-----------|----------|---------|
| a1  | r99  | `_TAG`    | 0        | TRUE    |
| a2  | r99  | `_NOTIFY` | 1        | TRUE    |
| a3  | r99  | `_ENRICH` | 2        | TRUE    |

`TagActions` :
| ID | action_ID | tag                       | color     |
|----|-----------|---------------------------|-----------|
| t1 | a1        | `critical-large-payload`  | `#FF0000` |

`NotifyActions` :
| ID | action_ID | channel | target | subject                       | template                                          | minimumSeverity |
|----|-----------|---------|--------|-------------------------------|---------------------------------------------------|-----------------|
| no1| a2        | `SLACK` | `#ops` | `Critical large payload on prod` | `MPL {{MessageGuid}} - flux {{IntegrationFlowName}} - {{Attachments[].Name}}` | `ERROR`         |

`EnrichActions` :
| ID | action_ID | targetFactField_source   | targetFactField_field | stringValue          |
|----|-----------|--------------------------|-----------------------|----------------------|
| e1 | a3        | `MessageProcessingLogs`  | `CustomStatus`        | `NeedsManualReview`  |

### Évaluation pour le MPL d'exemple

1. n2 : Status = "FAILED" → ✅
2. n3 : IntegrationArtifact.Type = "IntegrationFlow" ≠ "Test" → ✅
3. n4 (TRAVERSAL ANY Attachments) :
   - request.xml   : XML ✅, 12000 > 51200 ❌ → skip
   - payload.json  : XML ❌ → skip
   - stacktrace.log: XML ❌ → skip
   → `_ANY` ❌ (aucun matché)

→ n1 (GROUP AND) : `true AND true AND false AND ...` = ❌ → **rule ne matche pas**.

Aucune action n'est exécutée pour ce MPL.

### Variante qui matche

Modifions la pièce jointe XML pour 60000 bytes :
- request.xml : XML ✅, 60000 > 51200 ✅ → matche

→ n4 ✅
→ n8 (NONE Headers / X-Skip-Alert) : aucun header ne s'appelle "X-Skip-Alert" → ✅
→ n1 : tout ✅ → **rule matche**

Actions déclenchées dans l'ordre :
1. a1 TAG : MPL tagué `critical-large-payload` (rouge)
2. a2 NOTIFY : message Slack envoyé sur `#ops`
3. a3 ENRICH : `MPL.CustomStatus = "NeedsManualReview"`

---

## 10. Récapitulatif — couverture

Cet exemplier couvre **tous** les chemins du modèle :

| Aspect                          | Exemple                  |
| ------------------------------- | ------------------------ |
| Tous les `Operator`             | §1.1, 1.3, 1.4, 1.5, 1.6, 2.4 |
| Tous les `Combinator`           | §2.1, 2.2, 2.3           |
| Tous les `Quantifier`           | §4.1, 4.2, 4.3           |
| Toutes les `Cardinality`        | §3 (ONE), §4 (MANY)      |
| Tous les `NodeType`             | §1 (CONDITION), §2 (GROUP), §4 (TRAVERSAL) |
| Tous les `ActionType`           | §6.1, 6.2, 6.3, 6.4      |
| Tous les `ValueType`            | §1 (STRING/INTEGER/TIMESTAMP), §6.4 |
| Sémantique 1:0..1               | §1.6, §3.2               |
| Convention "default AND"        | §4.5                     |
| Composition complète            | §9                       |
| Anti-patterns bloqués           | §8                       |
