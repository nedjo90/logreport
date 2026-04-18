# CDS — Rules Engine MPL (modèle entreprise)

> Implémentation CDS complète et production-ready du modèle décrit dans
> `proposition/architecture.md`. Toutes les entités, projections, contraintes,
> indexes et annotations sont incluses.

---

## Structure

```
cds/
├── README.md                    ← ce fichier
├── _i18n/                       ← traductions (français défaut + anglais)
│   ├── i18n.properties
│   └── i18n_en.properties
├── db/                          ← couche persistance (entités CDS)
│   ├── _common/
│   │   ├── enums.cds            ← 8 énumérations (préfixe _ obligatoire)
│   │   └── aspects.cds          ← aspect TypedValue partagé (ADR-005)
│   ├── catalogue/
│   │   ├── FactSources.cds      ← catalogue des sources évaluables
│   │   └── FactFields.cds       ← catalogue des fields (clé composite)
│   ├── rules/
│   │   ├── Rules.cds            ← racine d'une règle
│   │   ├── ConditionNodes.cds   ← arbre STI complet (ADR-002)
│   │   └── ConditionValues.cds  ← valeurs typées (aspect TypedValue)
│   ├── actions/
│   │   ├── RuleActions.cds      ← base polymorphique
│   │   ├── TagActions.cds       ← CTI 1:1 TAG
│   │   ├── NotifyActions.cds    ← CTI 1:1 NOTIFY
│   │   ├── FilterActions.cds    ← CTI 1:1 FILTER
│   │   └── EnrichActions.cds    ← CTI 1:1 ENRICH (aspect TypedValue)
│   └── migrations/
│       └── post-deploy.sql      ← CHECK constraints + index partiels que CAP ne génère pas
└── srv/                         ← couche service (projections OData)
    ├── AdminService.cds         ← CRUD complet (admin)
    ├── CatalogService.cds       ← lecture catalogue (utilisateurs)
    └── RuntimeService.cds       ← actions/functions runtime (activate, evaluate...)
```

---

## Conventions appliquées

### Namespace unique

Tous les fichiers déclarent `namespace rules;` (cf. ADR-011).

### Préfixe `_` sur les énumérations

Contrainte framework CAP : les valeurs natives (`STRING`, `AND`, `IN`, `BETWEEN`...)
collisionnent avec types CDS / mots SQL. Toutes les valeurs portent le préfixe `_`
(cf. ADR-001). Les `default` doivent toujours utiliser la forme préfixée
(`default '_DRAFT'`).

### Annotations métier

- `@title` : libellé court (Fiori UI, OData label)
- `@description` : description longue (tooltip Fiori, doc OpenAPI)
- `@assert.*` : validations runtime gérées par CAP (range, format, unique)
- `@mandatory` : équivalent runtime de `not null` (message d'erreur user-friendly)
- `@cds.search` : champs indexés pour la recherche full-text OData
- `@cds.persistence.index` : indexes SQL générés par `cds deploy`
- `@odata.draft.enabled` : active le mode draft Fiori (édition asynchrone)

### NOT NULL — défense en profondeur

Pour chaque colonne structurellement obligatoire :
- `not null` (contrainte DB stricte, levée par le moteur SQL)
- `@mandatory` (validation handler CAP, message d'erreur user-friendly)

Les deux ensemble = double protection (DB + service).

### Indexes

Tous les indexes hot-path sont déclarés via `@cds.persistence.index` directement
dans les CDS. Les **index partiels uniques** (ex: racine unique par rule) ne
sont pas supportés par CAP → DDL séparé dans `migrations/post-deploy.sql`.

### CHECK constraints

CAP ne génère pas les CHECK natifs. Tous les CHECK (`priority > 0`,
`exactly 1 *Value non-null`, regex couleur) sont dans `migrations/post-deploy.sql`.

### i18n

Tous les `@title` et `@description` utilisent des clés `'{i18n>...}'` résolues
par CAP via les fichiers `_i18n/i18n.properties` (français par défaut) et
`i18n_en.properties` (anglais).

---

## Intégration dans le projet existant

### Étape 1 — Copier les fichiers

```bash
# Depuis la racine du projet IntegrationSuiteLogs/
cp -r proposition/cds/db/* IntegrationSuiteLogs/db/
cp -r proposition/cds/srv/* IntegrationSuiteLogs/srv/
cp -r proposition/cds/_i18n IntegrationSuiteLogs/
```

⚠️ Backup les CDS existants avant overwrite. Ce modèle remplace `db/Rules/*.cds`
en intégralité (8 entités au lieu de 9, voir architecture.md §12).

### Étape 2 — Vérifier la compilation

```bash
cd IntegrationSuiteLogs/
npx cds compile db/ srv/ -2 sql > /tmp/check.sql
# Inspecter /tmp/check.sql — doit contenir les 10 CREATE TABLE attendus
```

### Étape 3 — Déployer le schéma

```bash
# H2 / dev local
npx cds deploy --to sqlite:db.sqlite

# HANA / prod
npx cds deploy --to hana
```

### Étape 4 — Appliquer les migrations post-deploy

```bash
# Les CHECK natifs et index partiels uniques
psql -f db/migrations/post-deploy.sql                    # PostgreSQL
hdbsql -f db/migrations/post-deploy.sql                  # HANA
```

(Ou via Liquibase / Flyway en prod — voir `post-deploy.sql` pour les variantes
de syntaxe par moteur.)

### Étape 5 — Implémenter les handlers Java

Les 15 invariants applicatifs (H1-H15) doivent être codés en handlers Java
dans `srv/src/main/java/.../RulesValidationHandler.java`. Ils s'attachent
aux services via `@Before(event = { CqnService.EVENT_CREATE, CqnService.EVENT_UPDATE })`.

Voir `architecture.md` §6.2 pour la liste exhaustive.

---

## Audit rapide

| Aspect                               | Statut                          |
| ------------------------------------ | ------------------------------- |
| 10 entités persistées                | ✅ une par fichier              |
| 8 énumérations                       | ✅ centralisées dans `_common/enums.cds` |
| Aspect `TypedValue` partagé          | ✅ dans `_common/aspects.cds`   |
| `@assert.unique` sur les 1:1 CTI    | ✅ 5 contraintes (4 sous-actions + racine) |
| `@cds.persistence.index` hot-path    | ✅ 7 indexes déclarés           |
| `@cds.search` sur entités cherchables| ✅ Rules, FactSources, FactFields |
| `@odata.draft.enabled` sur Rules     | ✅ mode draft Fiori activé      |
| i18n complet                         | ✅ FR + EN                       |
| Services projections                 | ✅ Admin / Catalog / Runtime     |
| Capabilities OData restrictives      | ✅ par service                   |
| CHECK constraints DDL                | ✅ dans `post-deploy.sql`        |
| Index partiel unique racine          | ✅ dans `post-deploy.sql`        |

---

## Ce qui reste à faire (hors scope CDS)

- Handlers Java pour les 15 invariants (H1-H15)
- Boot check `@PostConstruct` pour les invariants B1-B3 (`expandPath` valide)
- Composants runtime : `RuleLoader`, `CdsDataAdapter`, `FactsBuilder`,
  `RuleBuilderFactory`, `TreeEvaluator`, `ActionDispatcher`
- Handlers d'actions : `TagHandler`, `NotifyHandler` (Slack/Email/Teams),
  `FilterHandler`, `EnrichHandler`
- Tests unitaires + intégration
- Sécurité applicative (`@restrict`, rôles) — actuellement commentée pour MVP
