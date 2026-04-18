-- ============================================================================
-- post-deploy.sql — DDL complémentaire au schéma généré par CAP
-- ============================================================================
--
-- À exécuter APRÈS `cds deploy` pour ajouter ce que CAP ne génère pas :
--
--   1. CHECK constraints natifs (cohérence colonnes value*, regex couleur,
--      enum strings, sequence/priority bornés)
--   2. Index partiels UNIQUE (racine unique par rule)
--
-- À intégrer dans Liquibase / Flyway en prod.
--
-- Cible principale : SAP HANA. Variantes PostgreSQL et notes H2 indiquées.
-- ============================================================================


-- ----------------------------------------------------------------------------
-- 1. CHECK constraints — Rules
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_RULES
    ADD CONSTRAINT ck_rules_priority_positive CHECK (priority > 0);


-- ----------------------------------------------------------------------------
-- 2. CHECK constraints — ConditionNodes
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_CONDITIONNODES
    ADD CONSTRAINT ck_conditionnodes_seq CHECK (sequence >= 0);


-- ----------------------------------------------------------------------------
-- 3. CHECK constraints — ConditionValues
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_CONDITIONVALUES
    ADD CONSTRAINT ck_conditionvalues_seq CHECK (sequence >= 0);

-- D9 : exactement 1 colonne *Value non-null par ligne (cf. ADR-005)
ALTER TABLE RULES_CONDITIONVALUES
    ADD CONSTRAINT ck_conditionvalues_one_value CHECK (
        (CASE WHEN stringValue    IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN integerValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN decimalValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN booleanValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN dateValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timeValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timestampValue IS NOT NULL THEN 1 ELSE 0 END)
      = 1
    );


-- ----------------------------------------------------------------------------
-- 4. CHECK constraints — RuleActions
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_RULEACTIONS
    ADD CONSTRAINT ck_ruleactions_seq CHECK (sequence >= 0);


-- ----------------------------------------------------------------------------
-- 5. CHECK constraints — TagActions
-- ----------------------------------------------------------------------------
-- D8 : color au format #RRGGBB (ou NULL)
-- HANA : pas de regex CHECK natif → utiliser LIKE pattern
ALTER TABLE RULES_TAGACTIONS
    ADD CONSTRAINT ck_tagactions_color CHECK (
        color IS NULL OR (
            LENGTH(color) = 7
            AND SUBSTR(color, 1, 1) = '#'
        )
    );

-- PostgreSQL — variante regex (à utiliser à la place de la précédente)
-- ALTER TABLE rules_tagactions
--     ADD CONSTRAINT ck_tagactions_color CHECK (
--         color IS NULL OR color ~ '^#[0-9A-Fa-f]{6}$'
--     );


-- ----------------------------------------------------------------------------
-- 6. CHECK constraints — NotifyActions
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_NOTIFYACTIONS
    ADD CONSTRAINT ck_notifyactions_channel CHECK (
        channel IN ('SLACK', 'EMAIL', 'TEAMS')
    );


-- ----------------------------------------------------------------------------
-- 7. CHECK constraints — FilterActions
-- ----------------------------------------------------------------------------
ALTER TABLE RULES_FILTERACTIONS
    ADD CONSTRAINT ck_filteractions_behaviour CHECK (
        behaviour IN ('INCLUDE', 'EXCLUDE')
    );


-- ----------------------------------------------------------------------------
-- 8. CHECK constraints — EnrichActions
-- ----------------------------------------------------------------------------
-- D9 : idem ConditionValues
ALTER TABLE RULES_ENRICHACTIONS
    ADD CONSTRAINT ck_enrichactions_one_value CHECK (
        (CASE WHEN stringValue    IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN integerValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN decimalValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN booleanValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN dateValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timeValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timestampValue IS NOT NULL THEN 1 ELSE 0 END)
      = 1
    );


-- ----------------------------------------------------------------------------
-- 9. INDEX PARTIEL UNIQUE — racine unique par rule (ADR-004)
-- ----------------------------------------------------------------------------
-- HANA (depuis HANA 2 SP04) : supporté
CREATE UNIQUE INDEX uk_conditionnodes_root
    ON RULES_CONDITIONNODES(rule_ID)
    WHERE parent_ID IS NULL;

-- PostgreSQL : exactement la même syntaxe
-- H2 (dev local) : NON SUPPORTÉ — invariant à enforcer en handler Java en dev
--   (la racine unique n'est garantie qu'à partir du déploiement HANA/PostgreSQL)


-- ----------------------------------------------------------------------------
-- 10. (Optionnel) CHECK transversal — cohérence type vs colonnes spécifiques
-- ----------------------------------------------------------------------------
-- Couvre les invariants H1, H2, H3 partiellement au niveau DB.
-- Préférable de garder en handler Java pour les messages d'erreur clairs.
-- Si on veut quand même un filet en DB :

-- ALTER TABLE RULES_CONDITIONNODES
--     ADD CONSTRAINT ck_conditionnodes_type_coherence CHECK (
--         (type = '_GROUP' AND combinator IS NOT NULL
--          AND factField_source_name IS NULL AND operator IS NULL
--          AND traversalSource_name IS NULL AND quantifier IS NULL)
--      OR (type = '_CONDITION' AND combinator IS NULL
--          AND factField_source_name IS NOT NULL AND operator IS NOT NULL
--          AND traversalSource_name IS NULL AND quantifier IS NULL)
--      OR (type = '_TRAVERSAL' AND combinator IS NULL
--          AND factField_source_name IS NULL AND operator IS NULL
--          AND traversalSource_name IS NOT NULL AND quantifier IS NOT NULL)
--     );


-- ============================================================================
-- Notes portabilité
-- ============================================================================
--
-- HANA :
--   - Tous les CHECK + index partiels supportés depuis SP04
--   - Pas de regex CHECK natif → utiliser LIKE / LOCATE pour le format couleur
--
-- PostgreSQL :
--   - Tout supporté nativement
--   - Regex CHECK : utiliser ~ ou ~* (case-insensitive)
--
-- H2 (dev local) :
--   - CHECK supportés mais pas les index partiels uniques
--   - L'unicité de la racine devra être enforced uniquement en handler Java
--     pendant le développement local
--   - Pour ne pas casser le déploiement H2, commenter la section 9 en dev
--
-- SQLite :
--   - Index partiel UNIQUE supporté depuis 3.8
--   - CHECK supportés
-- ============================================================================
