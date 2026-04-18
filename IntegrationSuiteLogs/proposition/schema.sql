-- ============================================================================
-- Rules Engine MPL — Schéma physique cible
-- ============================================================================
-- Cible : SAP HANA (production CAP) avec annotations PostgreSQL si différent.
-- Référence : architecture.md §5 + data-dictionary.md
--
-- CAP génère ~80% de ce DDL automatiquement depuis les CDS. Ce fichier sert :
-- 1. À valider le résultat attendu de la génération CAP
-- 2. À ajouter les CHECK constraints + partial indexes que CAP ne génère pas
-- 3. À documenter le schéma physique pour les DBA / l'équipe ops
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Drop sequence (utile en dev)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS RULES_ENRICHACTIONS    CASCADE;
DROP TABLE IF EXISTS RULES_FILTERACTIONS    CASCADE;
DROP TABLE IF EXISTS RULES_NOTIFYACTIONS    CASCADE;
DROP TABLE IF EXISTS RULES_TAGACTIONS       CASCADE;
DROP TABLE IF EXISTS RULES_RULEACTIONS      CASCADE;
DROP TABLE IF EXISTS RULES_CONDITIONVALUES  CASCADE;
DROP TABLE IF EXISTS RULES_CONDITIONNODES   CASCADE;
DROP TABLE IF EXISTS RULES_RULES            CASCADE;
DROP TABLE IF EXISTS RULES_FACTFIELDS       CASCADE;
DROP TABLE IF EXISTS RULES_FACTSOURCES      CASCADE;

-- ============================================================================
-- 1. CATALOGUE
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1.1 RULES_FACTSOURCES — catalogue des sources évaluables
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_FACTSOURCES (
    name                NVARCHAR(100)  NOT NULL,
    label               NVARCHAR(200),
    description         NVARCHAR(500),
    cardinality         NVARCHAR(5)    NOT NULL,
    parentSource_name   NVARCHAR(100),
    parentKeyField      NVARCHAR(100),
    expandPath          NVARCHAR(200),
    sequence            INTEGER        DEFAULT 0,

    -- managed
    createdAt           TIMESTAMP,
    createdBy           NVARCHAR(255),
    modifiedAt          TIMESTAMP,
    modifiedBy          NVARCHAR(255),

    CONSTRAINT pk_factsources             PRIMARY KEY (name),
    CONSTRAINT fk_factsources_parent      FOREIGN KEY (parentSource_name)
                                          REFERENCES RULES_FACTSOURCES(name)
                                          ON DELETE RESTRICT
);

CREATE INDEX ix_factsources_parent ON RULES_FACTSOURCES(parentSource_name);

-- ----------------------------------------------------------------------------
-- 1.2 RULES_FACTFIELDS — catalogue des fields évaluables
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_FACTFIELDS (
    source_name         NVARCHAR(100)  NOT NULL,
    field               NVARCHAR(100)  NOT NULL,
    valueType           NVARCHAR(15)   NOT NULL,
    label               NVARCHAR(200),
    description         NVARCHAR(500),
    nullable            BOOLEAN        DEFAULT TRUE,
    sequence            INTEGER        DEFAULT 0,

    -- managed
    createdAt           TIMESTAMP,
    createdBy           NVARCHAR(255),
    modifiedAt          TIMESTAMP,
    modifiedBy          NVARCHAR(255),

    CONSTRAINT pk_factfields              PRIMARY KEY (source_name, field),
    CONSTRAINT fk_factfields_source       FOREIGN KEY (source_name)
                                          REFERENCES RULES_FACTSOURCES(name)
                                          ON DELETE RESTRICT
);

CREATE INDEX ix_factfields_source ON RULES_FACTFIELDS(source_name);

-- ============================================================================
-- 2. DÉFINITION DES RÈGLES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.1 RULES_RULES — racine d'une règle
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_RULES (
    ID                  NVARCHAR(36)   NOT NULL,
    name                NVARCHAR(100)  NOT NULL,
    description         NVARCHAR(500),
    priority            INTEGER        DEFAULT 100,
    status              NVARCHAR(10)   NOT NULL DEFAULT '_DRAFT',

    -- managed
    createdAt           TIMESTAMP,
    createdBy           NVARCHAR(255),
    modifiedAt          TIMESTAMP,
    modifiedBy          NVARCHAR(255),

    CONSTRAINT pk_rules                   PRIMARY KEY (ID),
    CONSTRAINT uk_rules_name              UNIQUE (name),
    CONSTRAINT ck_rules_priority_positive CHECK (priority > 0)
);

CREATE INDEX ix_rules_status_priority ON RULES_RULES(status, priority ASC);

-- ----------------------------------------------------------------------------
-- 2.2 RULES_CONDITIONNODES — arbre de conditions (STI complet, ADR-002)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_CONDITIONNODES (
    ID                          NVARCHAR(36)   NOT NULL,
    rule_ID                     NVARCHAR(36)   NOT NULL,   -- dénormalisé (ADR-006)
    parent_ID                   NVARCHAR(36),              -- NULL = racine
    sequence                    INTEGER        DEFAULT 0,
    type                        NVARCHAR(10)   NOT NULL,

    -- spécifique _GROUP
    combinator                  NVARCHAR(5),

    -- spécifique _CONDITION
    factField_source_name       NVARCHAR(100),
    factField_field             NVARCHAR(100),
    operator                    NVARCHAR(15),

    -- spécifique _TRAVERSAL (STI complet, ADR-002)
    traversalSource_name        NVARCHAR(100),
    quantifier                  NVARCHAR(5),

    CONSTRAINT pk_conditionnodes          PRIMARY KEY (ID),
    CONSTRAINT fk_conditionnodes_rule     FOREIGN KEY (rule_ID)
                                          REFERENCES RULES_RULES(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT fk_conditionnodes_parent   FOREIGN KEY (parent_ID)
                                          REFERENCES RULES_CONDITIONNODES(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT fk_conditionnodes_factfield FOREIGN KEY (factField_source_name, factField_field)
                                          REFERENCES RULES_FACTFIELDS(source_name, field)
                                          ON DELETE RESTRICT,
    CONSTRAINT fk_conditionnodes_travsrc  FOREIGN KEY (traversalSource_name)
                                          REFERENCES RULES_FACTSOURCES(name)
                                          ON DELETE RESTRICT,
    CONSTRAINT uk_conditionnodes_siblings UNIQUE (parent_ID, sequence),
    CONSTRAINT ck_conditionnodes_seq      CHECK (sequence >= 0)
);

CREATE INDEX ix_conditionnodes_rule_parent
    ON RULES_CONDITIONNODES(rule_ID, parent_ID, sequence);

CREATE INDEX ix_conditionnodes_type
    ON RULES_CONDITIONNODES(type);

-- Index partiel UNIQUE — garantit racine unique par rule (ADR-004)
-- Syntaxe HANA : à valider, sinon créer un index normal + handler
-- Syntaxe PostgreSQL : exactement comme ci-dessous
CREATE UNIQUE INDEX uk_conditionnodes_root
    ON RULES_CONDITIONNODES(rule_ID)
    WHERE parent_ID IS NULL;

CREATE INDEX ix_conditionnodes_traversal
    ON RULES_CONDITIONNODES(traversalSource_name)
    WHERE type = '_TRAVERSAL';

CREATE INDEX ix_conditionnodes_factfield
    ON RULES_CONDITIONNODES(factField_source_name, factField_field)
    WHERE type = '_CONDITION';

-- ----------------------------------------------------------------------------
-- 2.3 RULES_CONDITIONVALUES — valeurs typées (aspect TypedValue, ADR-005)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_CONDITIONVALUES (
    ID                  NVARCHAR(36)   NOT NULL,
    node_ID             NVARCHAR(36)   NOT NULL,
    sequence            INTEGER        DEFAULT 0,

    -- aspect TypedValue
    stringValue         NVARCHAR(500),
    integerValue        BIGINT,
    decimalValue        DECIMAL(30, 10),
    booleanValue        BOOLEAN,
    dateValue           DATE,
    timeValue           TIME,
    timestampValue      TIMESTAMP,

    CONSTRAINT pk_conditionvalues         PRIMARY KEY (ID),
    CONSTRAINT fk_conditionvalues_node    FOREIGN KEY (node_ID)
                                          REFERENCES RULES_CONDITIONNODES(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT ck_conditionvalues_seq     CHECK (sequence >= 0),
    -- D9 : exactement 1 colonne *Value non-null
    CONSTRAINT ck_conditionvalues_one_value CHECK (
        (CASE WHEN stringValue    IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN integerValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN decimalValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN booleanValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN dateValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timeValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timestampValue IS NOT NULL THEN 1 ELSE 0 END)
      = 1
    )
);

CREATE INDEX ix_conditionvalues_node ON RULES_CONDITIONVALUES(node_ID, sequence);

-- ============================================================================
-- 3. ACTIONS (CTI 1:1, ADR-003)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 3.1 RULES_RULEACTIONS — base polymorphique
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_RULEACTIONS (
    ID                  NVARCHAR(36)   NOT NULL,
    rule_ID             NVARCHAR(36)   NOT NULL,
    type                NVARCHAR(15)   NOT NULL,
    sequence            INTEGER        DEFAULT 0,
    enabled             BOOLEAN        DEFAULT TRUE,

    CONSTRAINT pk_ruleactions             PRIMARY KEY (ID),
    CONSTRAINT fk_ruleactions_rule        FOREIGN KEY (rule_ID)
                                          REFERENCES RULES_RULES(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT ck_ruleactions_seq         CHECK (sequence >= 0)
);

CREATE INDEX ix_ruleactions_rule_seq ON RULES_RULEACTIONS(rule_ID, sequence);

-- ----------------------------------------------------------------------------
-- 3.2 RULES_TAGACTIONS — sous-action TAG (CTI 1:1)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_TAGACTIONS (
    ID                  NVARCHAR(36)   NOT NULL,
    action_ID           NVARCHAR(36)   NOT NULL,
    tag                 NVARCHAR(100)  NOT NULL,
    color               NVARCHAR(7),

    CONSTRAINT pk_tagactions              PRIMARY KEY (ID),
    CONSTRAINT uk_tagactions_action       UNIQUE (action_ID),         -- 1:1 garanti DB (D3)
    CONSTRAINT fk_tagactions_action       FOREIGN KEY (action_ID)
                                          REFERENCES RULES_RULEACTIONS(ID)
                                          ON DELETE CASCADE,
    -- D8 : color au format #RRGGBB (ou NULL)
    CONSTRAINT ck_tagactions_color        CHECK (color IS NULL OR color LIKE '#______')
    -- Pour HANA / PostgreSQL avec regex stricte :
    -- CHECK (color IS NULL OR color ~ '^#[0-9A-Fa-f]{6}$')
);

-- ----------------------------------------------------------------------------
-- 3.3 RULES_NOTIFYACTIONS — sous-action NOTIFY (CTI 1:1)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_NOTIFYACTIONS (
    ID                  NVARCHAR(36)   NOT NULL,
    action_ID           NVARCHAR(36)   NOT NULL,
    channel             NVARCHAR(20)   NOT NULL,
    target              NVARCHAR(500)  NOT NULL,
    subject             NVARCHAR(200),
    template            NVARCHAR(5000),
    minimumSeverity     NVARCHAR(10),

    CONSTRAINT pk_notifyactions           PRIMARY KEY (ID),
    CONSTRAINT uk_notifyactions_action    UNIQUE (action_ID),         -- 1:1 garanti DB (D3)
    CONSTRAINT fk_notifyactions_action    FOREIGN KEY (action_ID)
                                          REFERENCES RULES_RULEACTIONS(ID)
                                          ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- 3.4 RULES_FILTERACTIONS — sous-action FILTER (CTI 1:1)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_FILTERACTIONS (
    ID                  NVARCHAR(36)   NOT NULL,
    action_ID           NVARCHAR(36)   NOT NULL,
    behaviour           NVARCHAR(10)   NOT NULL,

    CONSTRAINT pk_filteractions           PRIMARY KEY (ID),
    CONSTRAINT uk_filteractions_action    UNIQUE (action_ID),         -- 1:1 garanti DB (D3)
    CONSTRAINT fk_filteractions_action    FOREIGN KEY (action_ID)
                                          REFERENCES RULES_RULEACTIONS(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT ck_filteractions_behaviour CHECK (behaviour IN ('INCLUDE', 'EXCLUDE'))
);

-- ----------------------------------------------------------------------------
-- 3.5 RULES_ENRICHACTIONS — sous-action ENRICH (CTI 1:1, aspect TypedValue)
-- ----------------------------------------------------------------------------
CREATE TABLE RULES_ENRICHACTIONS (
    ID                              NVARCHAR(36)    NOT NULL,
    action_ID                       NVARCHAR(36)    NOT NULL,
    targetFactField_source_name     NVARCHAR(100)   NOT NULL,
    targetFactField_field           NVARCHAR(100)   NOT NULL,

    -- aspect TypedValue
    stringValue                     NVARCHAR(500),
    integerValue                    BIGINT,
    decimalValue                    DECIMAL(30, 10),
    booleanValue                    BOOLEAN,
    dateValue                       DATE,
    timeValue                       TIME,
    timestampValue                  TIMESTAMP,

    CONSTRAINT pk_enrichactions           PRIMARY KEY (ID),
    CONSTRAINT uk_enrichactions_action    UNIQUE (action_ID),         -- 1:1 garanti DB (D3)
    CONSTRAINT fk_enrichactions_action    FOREIGN KEY (action_ID)
                                          REFERENCES RULES_RULEACTIONS(ID)
                                          ON DELETE CASCADE,
    CONSTRAINT fk_enrichactions_target    FOREIGN KEY (targetFactField_source_name, targetFactField_field)
                                          REFERENCES RULES_FACTFIELDS(source_name, field)
                                          ON DELETE RESTRICT,
    -- D9 : exactement 1 colonne *Value non-null
    CONSTRAINT ck_enrichactions_one_value CHECK (
        (CASE WHEN stringValue    IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN integerValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN decimalValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN booleanValue   IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN dateValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timeValue      IS NOT NULL THEN 1 ELSE 0 END)
      + (CASE WHEN timestampValue IS NOT NULL THEN 1 ELSE 0 END)
      = 1
    )
);

CREATE INDEX ix_enrichactions_target
    ON RULES_ENRICHACTIONS(targetFactField_source_name, targetFactField_field);

-- ============================================================================
-- 4. SEED MINIMAL (catalogue MPL — à exécuter une fois après création)
-- ============================================================================

-- 4.1 FactSources
INSERT INTO RULES_FACTSOURCES (name, label, cardinality, parentSource_name, parentKeyField, expandPath, sequence)
VALUES
    ('MessageProcessingLogs',                       'MPL',                  '_ONE',  NULL,                       NULL,           NULL,                       0),
    ('IntegrationArtifact',                         'Integration Artifact', '_ONE',  'MessageProcessingLogs',    NULL,           'integrationArtifact',      1),
    ('MessageProcessingLogErrorInformations',       'Error Information',    '_ONE',  'MessageProcessingLogs',    'MessageGuid',  'errorInformation',         2),
    ('MessageProcessingLogAttachments',             'Attachments',          '_MANY', 'MessageProcessingLogs',    'MessageGuid',  'attachments',              3),
    ('MessageProcessingLogCustomHeaderProperties',  'Custom Headers',       '_MANY', 'MessageProcessingLogs',    'MessageGuid',  'customHeaderProperties',   4),
    ('MessageProcessingLogRuns',                    'Runs',                 '_MANY', 'MessageProcessingLogs',    'MessageGuid',  'runs',                     5),
    ('MessageProcessingLogAdapterAttributes',       'Adapter Attributes',   '_MANY', 'MessageProcessingLogs',    'MessageGuid',  'adapterAttributes',        6);

-- 4.2 FactFields (extrait — étendre selon besoin)
INSERT INTO RULES_FACTFIELDS (source_name, field, valueType, label, nullable, sequence) VALUES
    ('MessageProcessingLogs',                       'Status',               '_STRING',    'Statut',         FALSE, 0),
    ('MessageProcessingLogs',                       'Sender',               '_STRING',    'Émetteur',       TRUE,  1),
    ('MessageProcessingLogs',                       'Receiver',             '_STRING',    'Destinataire',   TRUE,  2),
    ('MessageProcessingLogs',                       'IntegrationFlowName',  '_STRING',    'Nom du flux',    TRUE,  3),
    ('MessageProcessingLogs',                       'LogLevel',             '_STRING',    'Niveau de log',  TRUE,  4),
    ('MessageProcessingLogs',                       'LogStart',             '_TIMESTAMP', 'Début',          TRUE,  5),
    ('MessageProcessingLogs',                       'LogEnd',               '_TIMESTAMP', 'Fin',            TRUE,  6),
    ('MessageProcessingLogs',                       'CustomStatus',         '_STRING',    'Statut custom',  TRUE,  7),
    ('IntegrationArtifact',                         'Name',                 '_STRING',    'Nom artefact',   TRUE,  0),
    ('IntegrationArtifact',                         'Type',                 '_STRING',    'Type artefact',  TRUE,  1),
    ('MessageProcessingLogErrorInformations',       'Type',                 '_STRING',    'Type d''erreur', TRUE,  0),
    ('MessageProcessingLogErrorInformations',       'LastErrorModelStepId', '_STRING',    'Étape erreur',   TRUE,  1),
    ('MessageProcessingLogAttachments',             'Name',                 '_STRING',    'Nom PJ',         TRUE,  0),
    ('MessageProcessingLogAttachments',             'ContentType',          '_STRING',    'MIME',           TRUE,  1),
    ('MessageProcessingLogAttachments',             'PayloadSize',          '_INTEGER',   'Taille',         TRUE,  2),
    ('MessageProcessingLogCustomHeaderProperties',  'Name',                 '_STRING',    'Nom header',     TRUE,  0),
    ('MessageProcessingLogCustomHeaderProperties',  'Value',                '_STRING',    'Valeur header',  TRUE,  1);

-- ============================================================================
-- 5. NOTES PORTABILITÉ
-- ============================================================================
-- HANA :
--   - NVARCHAR au lieu de VARCHAR (Unicode natif)
--   - Index partiels supportés (CREATE INDEX ... WHERE ...)
--   - CHECK constraints supportés (depuis HANA 2 SP05)
--   - Pas de regex CHECK natif — utiliser LIKE ou colonne calculée
--
-- PostgreSQL :
--   - Remplacer NVARCHAR par VARCHAR
--   - Remplacer "color LIKE '#______'" par "color ~ '^#[0-9A-Fa-f]{6}$'" (regex)
--   - Tout le reste fonctionne tel quel
--
-- H2 (dev local) :
--   - Pas de support index partiel UNIQUE → uk_conditionnodes_root devient
--     un invariant applicatif Java en dev
--   - CHECK constraints supportés
--
-- CAP génère le DDL via `cds deploy` ou `cds compile -2 sql`. Le DDL
-- ci-dessus correspond au résultat ATTENDU. Les CHECK + index partiels
-- ne sont PAS générés par CAP automatiquement → à appliquer en migration
-- séparée (Liquibase / Flyway / SQL post-deploy).
-- ============================================================================
