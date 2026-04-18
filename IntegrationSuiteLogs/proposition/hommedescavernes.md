# Le Rules Engine expliqué à un homme des cavernes

> Note technique au passage : **on est en CAP**. On ne crée **jamais de tables
> directement**. On définit des **entités CDS** (la description du monde),
> on les expose via des **projections** dans des services (`Admin`,
> `Catalogue`...). C'est CAP qui se charge tout seul de fabriquer les
> tables SQL, les FK, les index — comme le forgeron du clan qui transforme
> ton dessin en outil.

---

## 1. Le problème — Toi voir mammouth

Toi, homme des cavernes, tu surveilles les **mammouths** qui passent près
de la grotte. Pour nous, les "mammouths" ce sont les **MessageProcessingLogs**
(MPL) qui sortent de SAP Integration Suite. Chaque message qui circule dans
l'usine, c'est un mammouth qui passe.

Toi pas avoir le temps de regarder chaque mammouth toi-même. Trop de mammouths.
Toi vouloir que la grotte regarde **toute seule** et te prévienne quand un
mammouth bizarre passe. Mammouth bizarre = mammouth blessé, mammouth trop
gros, mammouth qui sent mauvais, mammouth qui porte trop de pucerons.

C'est ça qu'on appelle un **moteur de règles**.

---

## 2. La règle — Toi décider quoi regarder

Une **règle** = une phrase comme :

> "Si le mammouth est blessé ET qu'il porte au moins une grosse pierre,
> alors marque-le rouge ET crie au chef."

Cette phrase a deux parties :

1. La **condition** : "si... ET ... ET ..." (le SI)
2. Les **actions** : "marque rouge, crie au chef" (le ALORS)

Dans notre modèle :
- La règle = entité **`Rules`**
- La condition = arbre d'entités **`ConditionNodes`** (on voit pourquoi un
  arbre dans un instant)
- Les actions = entités **`RuleActions`** + leurs sous-entités selon le type

---

## 3. Le catalogue — Toi savoir nommer les choses

Avant de pouvoir dire "mammouth blessé", il faut que **la grotte sache** ce
que veut dire "blessé" et "mammouth". Donc on garde un **catalogue** des
choses qu'on sait reconnaître.

### 3.1 `FactSources` — la liste des bêtes

Le catalogue des "**sortes de choses**" qu'on peut observer :

- Le mammouth lui-même (`MessageProcessingLogs`)
- Sa fourrure (`Attachments` — il en a plein, **collection**)
- Sa blessure (`ErrorInformation` — il en a une seule ou aucune)
- Ses pas (`Runs`, et chaque pas a des sous-pas `RunSteps`)

Pour chaque "sorte de chose" on note :
- Son **nom** (`name`)
- Si y'en a **un** ou **plusieurs** (`cardinality`: `_ONE` ou `_MANY`)
- Qui est son **parent** (un Attachment appartient au mammouth)
- Comment **aller le chercher** dans le mammouth (`expandPath`)

### 3.2 `FactFields` — ce qu'on regarde sur la bête

Pour chaque sorte de chose, on liste les **trucs qu'on peut mesurer dessus** :

- Sur le mammouth : `Status`, `Sender`, `LogLevel`...
- Sur une fourrure : `Name`, `ContentType`, `PayloadSize`...
- Sur la blessure : `Type`, `LastErrorModelStepId`...

Pour chaque truc, on note **quel genre de mesure** c'est :
- Un mot (`_STRING`)
- Un nombre entier (`_INTEGER`)
- Un nombre à virgule (`_DECIMAL`)
- Vrai ou faux (`_BOOLEAN`)
- Une date, une heure, un instant (`_DATE`, `_TIME`, `_TIMESTAMP`)

→ Sans ce catalogue, **toi pas pouvoir écrire de règle**. C'est le dictionnaire
de la grotte. Toi remplir ce dictionnaire **une fois pour toutes**, et après
toi écrire autant de règles que tu veux dessus.

---

## 4. L'arbre de conditions — Toi poser des questions en cascade

Une condition simple, c'est facile : "le mammouth est blessé". Mais une
règle réelle ressemble plutôt à :

> "Mammouth blessé ET (mammouth gros OU mammouth puant) ET au moins
> une fourrure plus longue qu'un bras"

C'est trop compliqué pour une seule phrase plate. Donc on dessine un **arbre** :

```
└─ ET ("toutes les branches doivent être vraies")
   ├─ "blessé ?"
   ├─ OU ("au moins une branche vraie")
   │   ├─ "gros ?"
   │   └─ "puant ?"
   └─ "Pour CHAQUE fourrure : longue > bras ?" → AU MOINS UNE doit l'être
```

Chaque "boîte" dans l'arbre = un **`ConditionNodes`**. Il y a **trois sortes**
de boîtes :

### 4.1 `_GROUP` — la boîte qui combine

C'est juste un **ET** ou un **OU** au-dessus de plusieurs autres boîtes.
La boîte elle-même ne pose pas de question, elle dit juste "comment combiner
les réponses des boîtes en dessous".

Champ important : `combinator` = `_AND` ou `_OR`.

### 4.2 `_CONDITION` — la boîte qui pose une vraie question

C'est une **feuille** de l'arbre. Elle dit :
- Quel **truc** on regarde (`factField` → pointe vers le catalogue)
- Quel **test** on fait (`operator` : `_EQ`, `_GT`, `_CONTAINS`, `_IN`...)
- Avec quelle(s) **valeur(s)** (`ConditionValues` — entités séparées)

Exemple : "le `Status` du mammouth est `_EQ` à `FAILED`".

### 4.3 `_TRAVERSAL` — la boîte qui regarde tout un troupeau

Quand on a une **collection** (plusieurs fourrures, plusieurs pas), on ne
peut pas dire "la fourrure est longue" — laquelle ? Donc on dit :

> "Pour CHAQUE fourrure, regarder si elle est longue.
> Et combiner les réponses comme ça : (au moins une / toutes / aucune)"

C'est ça le TRAVERSAL. Champs importants :
- `traversalSource` : sur quelle collection on itère (les fourrures)
- `quantifier` : `_ANY` (au moins une), `_ALL` (toutes), `_NONE` (aucune)

→ En dessous d'un TRAVERSAL, on met des CONDITION qui parlent de **un seul**
élément à la fois (une fourrure à la fois, pas toutes).

### 4.4 La racine de l'arbre

Une règle a **une seule** boîte tout en haut. Toujours. Si tu veux dire
"A et B et C", tu mets un `_GROUP _AND` en haut avec trois enfants.
Tu ne peux PAS avoir deux boîtes au sommet — la grotte ne saurait pas comment
les combiner.

(Techniquement : un `ConditionNodes` avec `parent_ID IS NULL` est une racine.
Un index unique en DB garantit qu'il n'y en a qu'une par règle.)

---

## 5. Les actions — Toi décider quoi faire

Quand la condition est vraie (l'arbre tout entier répond OUI), on déclenche
les actions de la règle. Une règle peut avoir **plusieurs actions**, exécutées
**dans l'ordre** (`sequence` ASC).

Les quatre sortes d'actions disponibles :

### 5.1 `_TAG` — Marquer le mammouth

Tu colles une étiquette dessus : "critical", "à revoir", "ok"...
Optionnellement avec une couleur (rouge, jaune, vert).

Sous-entité : `TagActions` (`tag`, `color`).

### 5.2 `_NOTIFY` — Crier au chef

Tu envoies un message dans un canal :
- Slack (`#alerts`)
- Email (`ops@x.fr`)
- Teams

Sous-entité : `NotifyActions` (`channel`, `target`, `subject`, `template`).

### 5.3 `_FILTER` — Cacher ou montrer le mammouth

Tu décides si ce mammouth doit apparaître dans une vue donnée
(`INCLUDE` ou `EXCLUDE`). Pratique pour faire des tableaux de bord
"mammouths réussis seulement".

Sous-entité : `FilterActions` (`behaviour`).

### 5.4 `_ENRICH` — Écrire un truc en plus sur le mammouth

Tu rajoutes une info sur le mammouth après l'avoir analysé :
"CustomStatus = NeedsManualReview". Comme un poteau qu'on plante à côté
du mammouth pour le retrouver plus tard.

Sous-entité : `EnrichActions` (`targetFactField` + colonne typée selon le type).

---

## 6. Easy Rules — Le sage qui exécute les règles

Toi, tu **écris** les règles dans ta grotte (CRUD via OData). Mais quand un
nouveau mammouth passe, c'est qui qui regarde s'il matche les règles ?

C'est **Easy Rules** (`org.jeasy:easy-rules-core`) — une petite bibliothèque
Java. Elle fait trois choses :

1. **Charger** toutes les règles `_ACTIVE` triées par priorité ASC
   (priorité 1 d'abord, priorité 100 après)
2. **Pour chaque règle** : évaluer la condition. Si vrai → exécuter les actions.
3. Continuer à la règle suivante.

Notre code Java écrit autour : `RuleLoader`, `CdsDataAdapter` (qui charge le
mammouth depuis SAP IS), `TreeEvaluator` (qui parcourt l'arbre récursivement),
`ActionDispatcher` (qui exécute les actions).

Easy Rules ne sait **pas** parcourir un arbre tout seul. Il sait juste
"appelle ce `Predicate<Facts>` et si ça renvoie true, fais ce truc". Notre
`TreeEvaluator` est ce `Predicate`.

---

## 7. CAP — Comment toi écrire tout ça dans la pierre

**Important** : on est en **CAP** (Cloud Application Programming). En CAP,
on ne fait **jamais** de `CREATE TABLE` à la main.

### 7.1 Le flux normal

Toi, tu écris des **entités CDS** dans des fichiers `.cds` :

```cds
namespace rules;

entity Rules : cuid, managed {
    name     : String(100) not null;
    priority : Integer default 100;
    status   : EntityStatus default '_DRAFT' not null;
    nodes    : Composition of many ConditionNodes on nodes.rule = $self;
    actions  : Composition of many RuleActions    on actions.rule = $self;
}
```

Ça c'est l'**entité** (la description du monde, comme tes pictogrammes sur
le mur de la grotte).

Ensuite tu écris une **projection** dans un service :

```cds
service Admin {
    entity Rules as projection on rules.Rules;
}
```

Et CAP génère **tout seul** :
- La table SQL `RULES_RULES` avec les bonnes colonnes, FK, index
- Les endpoints OData `/Admin/Rules` (GET, POST, PUT, DELETE)
- La validation des types
- Les cascades sur les compositions

C'est comme le forgeron du clan : toi tu lui montres ton dessin sur le mur,
lui il fabrique l'outil. Tu n'as pas besoin de tailler la pierre toi-même.

### 7.2 Vocabulaire CAP qui revient souvent

| Mot CAP                  | Ce que ça veut dire en cavernois                                |
| ------------------------ | --------------------------------------------------------------- |
| **entité**               | La sorte de chose qu'on stocke (mammouth, fourrure, règle...)  |
| **projection**           | Comment on l'expose dans un service (qui peut lire/écrire)     |
| **service**              | Le point d'entrée OData (Admin, Catalogue...)                  |
| **`cuid`**               | Aspect qui ajoute un ID UUID auto                              |
| **`managed`**            | Aspect qui ajoute `createdAt`, `createdBy`, `modifiedAt`...    |
| **aspect** (`TypedValue`)| Bout d'entité réutilisable (mixin), partagé entre plusieurs   |
| **Association**          | Lien vers une autre entité (clé étrangère côté SQL)            |
| **Composition**          | Lien fort où l'enfant meurt si le parent meurt (CASCADE)       |
| **`@assert.unique`**     | Contrainte d'unicité qu'on demande à CAP de générer            |
| **handler `@Before`**    | Code Java qui s'exécute avant chaque CREATE/UPDATE             |

### 7.3 Ce que CAP fait pour toi (tu n'as **pas** à le faire)

- Créer les tables SQL
- Générer les FK et les index PK
- Convertir tes types CDS (`String(100)`) en types SQL (`NVARCHAR(100)`)
- Câbler les endpoints OData CRUD
- Cascade sur les compositions

### 7.4 Ce que CAP ne fait **pas** (et qu'il faut compléter)

- Les **`CHECK` constraints** custom (ex: "exactement une colonne `*Value` non-null")
  → DDL séparé via Liquibase / Flyway
- Les **index partiels uniques** (`WHERE parent_ID IS NULL`) → DDL séparé
- Les **invariants applicatifs** complexes (acyclicité, cohérence cross-table)
  → handlers Java `@Before(CREATE|UPDATE)`
- Le **boot check** qui valide que `expandPath` correspond à un vrai chemin
  CSN → `@PostConstruct` Spring

---

## 8. Récap visuel — toi voir tout d'un coup

```
TU PRÉPARES LA GROTTE :
   Catalogue (FactSources + FactFields)  ← peuplé une fois pour toutes
       ↓
   Tu écris des Rules avec des arbres ConditionNodes + des RuleActions
       ↓
   Tu actives la rule (status = _ACTIVE)

UN MAMMOUTH PASSE :
   SAP IS envoie un MPL
       ↓
   RuleLoader charge toutes les rules _ACTIVE (par priorité)
       ↓
   CdsDataAdapter charge le MPL avec ses associations (expand)
       ↓
   Pour chaque rule :
      TreeEvaluator parcourt l'arbre récursivement
         ↓
      Si match → ActionDispatcher exécute les actions dans l'ordre
         ↓
      Mammouth tagué / chef notifié / mammouth filtré / mammouth enrichi
```

---

## 9. Les 5 trucs à retenir absolument

1. **CAP, pas SQL direct.** On écrit des entités CDS + projections.
   CAP fabrique la DB.

2. **Le catalogue d'abord.** Sans `FactSources` et `FactFields` peuplés,
   aucune règle n'est écrivable.

3. **Une rule = une racine d'arbre.** Un seul `ConditionNodes` avec
   `parent_ID IS NULL`. Si tu veux combiner plusieurs sous-conditions,
   tu mets un `_GROUP` racine.

4. **Trois sortes de nodes** : `_GROUP` (combine), `_CONDITION` (teste),
   `_TRAVERSAL` (itère sur une collection).

5. **Quatre sortes d'actions** : `_TAG`, `_NOTIFY`, `_FILTER`, `_ENRICH`
   — chacune dans sa propre sous-entité (CTI 1:1).

---

## 10. Vocabulaire de survie en cas de réunion technique

| Si quelqu'un dit...                 | Tu peux comprendre...                                  |
| ----------------------------------- | ------------------------------------------------------ |
| "STI complet sur ConditionNodes"    | Les 3 types de nodes vivent dans la même table         |
| "CTI 1:1 sur RuleActions"           | Chaque type d'action a sa propre table liée 1:1        |
| "Aspect TypedValue partagé"         | Les 7 colonnes de valeurs typées sont définies une fois et réutilisées |
| "Dénormalisation de `rule_ID`"      | On stocke la rule sur chaque node pour aller plus vite |
| "Index partiel unique sur la racine"| Une seule racine garantie par rule, en DB              |
| "Boot check sur `expandPath`"       | Au démarrage, on vérifie que les paths CAP sont valides|
| "Easy Rules en ASC sur priority"    | Priorité 1 évaluée avant priorité 100                  |

---

Voilà. Maintenant toi savoir tout. Toi pouvoir aller chasser mammouths
en paix.
