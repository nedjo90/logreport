
DROP VIEW IF EXISTS Admin_EnrichActions;
DROP VIEW IF EXISTS Admin_FilterActions;
DROP VIEW IF EXISTS Admin_NotifyActions;
DROP VIEW IF EXISTS Admin_TagActions;
DROP VIEW IF EXISTS Admin_RuleActions;
DROP VIEW IF EXISTS Admin_Rules;
DROP VIEW IF EXISTS Admin_TraversalNodes;
DROP VIEW IF EXISTS Admin_ConditionValues;
DROP VIEW IF EXISTS Admin_FactSources;
DROP VIEW IF EXISTS Admin_FactFields;
DROP VIEW IF EXISTS Admin_ConditionNodes;
DROP TABLE IF EXISTS cds_outbox_Messages;
DROP TABLE IF EXISTS rules_rulesactions_EnrichActions;
DROP TABLE IF EXISTS rules_rulesactions_FilterActions;
DROP TABLE IF EXISTS rules_rulesactions_NotifyActions;
DROP TABLE IF EXISTS rules_rulesactions_TagActions;
DROP TABLE IF EXISTS rules_rulesactions_RuleActions;
DROP TABLE IF EXISTS rules_rules_Rules;
DROP TABLE IF EXISTS rules_traversalnodes_TraversalNodes;
DROP TABLE IF EXISTS rules_conditionvalues_ConditionValues;
DROP TABLE IF EXISTS rules_factsources_FactSources;
DROP TABLE IF EXISTS rules_factfields_FactFields;
DROP TABLE IF EXISTS rules_conditionnodes_ConditionNodes;

CREATE TABLE rules_conditionnodes_ConditionNodes (
  ID NVARCHAR(36) NOT NULL,
  sequence INTEGER DEFAULT 0,
  type NVARCHAR(10),
  combinator NVARCHAR(5),
  factField_source_name NVARCHAR(100),
  factField_field NVARCHAR(100),
  operator NVARCHAR(15),
  rule_ID NVARCHAR(36),
  parent_ID NVARCHAR(36),
  PRIMARY KEY(ID),
  CONSTRAINT rules_conditionnodes_ConditionNodes_siblingOrder UNIQUE (parent_ID, sequence)
);

CREATE TABLE rules_factfields_FactFields (
  createdAt TIMESTAMP(7),
  createdBy NVARCHAR(255),
  modifiedAt TIMESTAMP(7),
  modifiedBy NVARCHAR(255),
  source_name NVARCHAR(100) NOT NULL,
  field NVARCHAR(100) NOT NULL,
  valueType NVARCHAR(15),
  label NVARCHAR(200),
  description NVARCHAR(500),
  nullable BOOLEAN DEFAULT TRUE,
  sequence INTEGER DEFAULT 0,
  PRIMARY KEY(source_name, field)
);

CREATE TABLE rules_factsources_FactSources (
  createdAt TIMESTAMP(7),
  createdBy NVARCHAR(255),
  modifiedAt TIMESTAMP(7),
  modifiedBy NVARCHAR(255),
  name NVARCHAR(100) NOT NULL,
  label NVARCHAR(200),
  description NVARCHAR(500),
  cardinality NVARCHAR(5),
  parentSource_name NVARCHAR(100),
  parentKeyField NVARCHAR(100),
  expandPath NVARCHAR(255),
  sequence INTEGER DEFAULT 0,
  PRIMARY KEY(name),
  CONSTRAINT rules_factsources_FactSources_byName UNIQUE (name)
);

CREATE TABLE rules_conditionvalues_ConditionValues (
  ID NVARCHAR(36) NOT NULL,
  node_ID NVARCHAR(36),
  sequence INTEGER DEFAULT 0,
  stringValue NVARCHAR(500),
  integerValue BIGINT,
  decimalValue DECIMAL(30, 10),
  booleanValue BOOLEAN,
  dateValue DATE,
  timeValue TIME,
  timestampValue TIMESTAMP(7),
  PRIMARY KEY(ID)
);

CREATE TABLE rules_traversalnodes_TraversalNodes (
  ID NVARCHAR(36) NOT NULL,
  node_ID NVARCHAR(36),
  traversalSource_name NVARCHAR(100),
  quantifier NVARCHAR(5),
  PRIMARY KEY(ID)
);

CREATE TABLE rules_rules_Rules (
  ID NVARCHAR(36) NOT NULL,
  createdAt TIMESTAMP(7),
  createdBy NVARCHAR(255),
  modifiedAt TIMESTAMP(7),
  modifiedBy NVARCHAR(255),
  name NVARCHAR(100),
  description NVARCHAR(500),
  priority INTEGER DEFAULT 100,
  status NVARCHAR(10) DEFAULT 'DRAFT',
  rootNode_ID NVARCHAR(36),
  PRIMARY KEY(ID),
  CONSTRAINT rules_rules_Rules_byName UNIQUE (name)
);

CREATE TABLE rules_rulesactions_RuleActions (
  ID NVARCHAR(36) NOT NULL,
  rule_ID NVARCHAR(36),
  type NVARCHAR(15),
  sequence INTEGER DEFAULT 0,
  enabled BOOLEAN DEFAULT TRUE,
  PRIMARY KEY(ID)
);

CREATE TABLE rules_rulesactions_TagActions (
  ID NVARCHAR(36) NOT NULL,
  action_ID NVARCHAR(36),
  tag NVARCHAR(100),
  color NVARCHAR(7),
  PRIMARY KEY(ID)
);

CREATE TABLE rules_rulesactions_NotifyActions (
  ID NVARCHAR(36) NOT NULL,
  action_ID NVARCHAR(36),
  channel NVARCHAR(20),
  target NVARCHAR(500),
  subject NVARCHAR(200),
  template NVARCHAR(5000),
  minimumSeverity NVARCHAR(10),
  PRIMARY KEY(ID)
);

CREATE TABLE rules_rulesactions_FilterActions (
  ID NVARCHAR(36) NOT NULL,
  action_ID NVARCHAR(36),
  behaviour NVARCHAR(10),
  PRIMARY KEY(ID)
);

CREATE TABLE rules_rulesactions_EnrichActions (
  ID NVARCHAR(36) NOT NULL,
  action_ID NVARCHAR(36),
  targetFactField_source_name NVARCHAR(100),
  targetFactField_field NVARCHAR(100),
  stringValue NVARCHAR(500),
  integerValue BIGINT,
  decimalValue DECIMAL(30, 10),
  booleanValue BOOLEAN,
  dateValue DATE,
  timeValue TIME,
  timestampValue TIMESTAMP(7),
  PRIMARY KEY(ID)
);

CREATE TABLE cds_outbox_Messages (
  ID NVARCHAR(36) NOT NULL,
  timestamp TIMESTAMP(7),
  target NVARCHAR(255),
  msg NCLOB,
  attempts INTEGER DEFAULT 0,
  "PARTITION" INTEGER DEFAULT 0,
  lastError NCLOB,
  lastAttemptTimestamp TIMESTAMP(7),
  status NVARCHAR(23),
  task NVARCHAR(255),
  appid NVARCHAR(255),
  PRIMARY KEY(ID)
);

CREATE VIEW Admin_ConditionNodes AS SELECT
  ConditionNodes_0.ID,
  ConditionNodes_0.sequence,
  ConditionNodes_0.type,
  ConditionNodes_0.combinator,
  ConditionNodes_0.factField_source_name,
  ConditionNodes_0.factField_field,
  ConditionNodes_0.operator,
  ConditionNodes_0.rule_ID,
  ConditionNodes_0.parent_ID
FROM rules_conditionnodes_ConditionNodes AS ConditionNodes_0;

CREATE VIEW Admin_FactFields AS SELECT
  FactFields_0.createdAt,
  FactFields_0.createdBy,
  FactFields_0.modifiedAt,
  FactFields_0.modifiedBy,
  FactFields_0.source_name,
  FactFields_0.field,
  FactFields_0.valueType,
  FactFields_0.label,
  FactFields_0.description,
  FactFields_0.nullable,
  FactFields_0.sequence
FROM rules_factfields_FactFields AS FactFields_0;

CREATE VIEW Admin_FactSources AS SELECT
  FactSources_0.createdAt,
  FactSources_0.createdBy,
  FactSources_0.modifiedAt,
  FactSources_0.modifiedBy,
  FactSources_0.name,
  FactSources_0.label,
  FactSources_0.description,
  FactSources_0.cardinality,
  FactSources_0.parentSource_name,
  FactSources_0.parentKeyField,
  FactSources_0.expandPath,
  FactSources_0.sequence
FROM rules_factsources_FactSources AS FactSources_0;

CREATE VIEW Admin_ConditionValues AS SELECT
  ConditionValues_0.ID,
  ConditionValues_0.node_ID,
  ConditionValues_0.sequence,
  ConditionValues_0.stringValue,
  ConditionValues_0.integerValue,
  ConditionValues_0.decimalValue,
  ConditionValues_0.booleanValue,
  ConditionValues_0.dateValue,
  ConditionValues_0.timeValue,
  ConditionValues_0.timestampValue
FROM rules_conditionvalues_ConditionValues AS ConditionValues_0;

CREATE VIEW Admin_TraversalNodes AS SELECT
  TraversalNodes_0.ID,
  TraversalNodes_0.node_ID,
  TraversalNodes_0.traversalSource_name,
  TraversalNodes_0.quantifier
FROM rules_traversalnodes_TraversalNodes AS TraversalNodes_0;

CREATE VIEW Admin_Rules AS SELECT
  Rules_0.ID,
  Rules_0.createdAt,
  Rules_0.createdBy,
  Rules_0.modifiedAt,
  Rules_0.modifiedBy,
  Rules_0.name,
  Rules_0.description,
  Rules_0.priority,
  Rules_0.status,
  Rules_0.rootNode_ID
FROM rules_rules_Rules AS Rules_0;

CREATE VIEW Admin_RuleActions AS SELECT
  RuleActions_0.ID,
  RuleActions_0.rule_ID,
  RuleActions_0.type,
  RuleActions_0.sequence,
  RuleActions_0.enabled
FROM rules_rulesactions_RuleActions AS RuleActions_0;

CREATE VIEW Admin_TagActions AS SELECT
  TagActions_0.ID,
  TagActions_0.action_ID,
  TagActions_0.tag,
  TagActions_0.color
FROM rules_rulesactions_TagActions AS TagActions_0;

CREATE VIEW Admin_NotifyActions AS SELECT
  NotifyActions_0.ID,
  NotifyActions_0.action_ID,
  NotifyActions_0.channel,
  NotifyActions_0.target,
  NotifyActions_0.subject,
  NotifyActions_0.template,
  NotifyActions_0.minimumSeverity
FROM rules_rulesactions_NotifyActions AS NotifyActions_0;

CREATE VIEW Admin_FilterActions AS SELECT
  FilterActions_0.ID,
  FilterActions_0.action_ID,
  FilterActions_0.behaviour
FROM rules_rulesactions_FilterActions AS FilterActions_0;

CREATE VIEW Admin_EnrichActions AS SELECT
  EnrichActions_0.ID,
  EnrichActions_0.action_ID,
  EnrichActions_0.targetFactField_source_name,
  EnrichActions_0.targetFactField_field,
  EnrichActions_0.stringValue,
  EnrichActions_0.integerValue,
  EnrichActions_0.decimalValue,
  EnrichActions_0.booleanValue,
  EnrichActions_0.dateValue,
  EnrichActions_0.timeValue,
  EnrichActions_0.timestampValue
FROM rules_rulesactions_EnrichActions AS EnrichActions_0;
