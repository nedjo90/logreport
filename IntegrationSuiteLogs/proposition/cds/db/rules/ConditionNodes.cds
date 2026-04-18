/**
 * ============================================================================
 * ConditionNodes — Arbre de conditions (STI complet, ADR-002)
 * ============================================================================
 *
 * Single-Table Inheritance complet : les 3 sous-types (`_GROUP`, `_CONDITION`,
 * `_TRAVERSAL`) cohabitent dans la même table, discriminés par `type`.
 *
 * Colonnes structurellement nullables car spécifiques à un sous-type :
 *   _GROUP     ⇒ combinator non null
 *   _CONDITION ⇒ factField + operator non null
 *   _TRAVERSAL ⇒ traversalSource + quantifier non null
 *
 * Cohérence vérifiée par invariants applicatifs H1, H2, H3 (handler Java).
 *
 * `rule_ID` est dénormalisé (ADR-006) : tous les nodes de la chaîne `parent`
 * partagent le même `rule_ID`. Permet de charger l'arbre complet en une
 * seule query (`WHERE rule_ID = X`).
 *
 * Racine de l'arbre = ConditionNode avec `parent_ID IS NULL`. Unicité
 * garantie par index partiel UNIQUE (cf. migrations/post-deploy.sql).
 * ============================================================================
 */

namespace rules;

using { cuid }                   from '@sap/cds/common';
using {
    rules.NodeType,
    rules.Combinator,
    rules.Operator,
    rules.Quantifier
}                                from '../_common/enums';
using { rules.Rules }            from './Rules';
using { rules.ConditionValues }  from './ConditionValues';
using { rules.FactFields }       from '../catalogue/FactFields';
using { rules.FactSources }      from '../catalogue/FactSources';

@title:       '{i18n>ConditionNodes}'
@description: '{i18n>ConditionNodes_desc}'
@assert.unique: {
    siblingOrder: [parent, sequence]
}
@cds.persistence.index: [
    { name: 'ix_conditionnodes_rule_parent', columns: ['rule_ID', 'parent_ID', 'sequence'] },
    { name: 'ix_conditionnodes_type',        columns: ['type'] },
    { name: 'ix_conditionnodes_factfield',   columns: ['factField_source_name', 'factField_field'] },
    { name: 'ix_conditionnodes_traversal',   columns: ['traversalSource_name'] }
]
entity ConditionNodes : cuid {

    @title:       '{i18n>ConditionNodes_rule}'
    @description: '{i18n>ConditionNodes_rule_desc}'
    @mandatory
    rule              : Association to Rules not null;

    @title:       '{i18n>ConditionNodes_parent}'
    @description: '{i18n>ConditionNodes_parent_desc}'
    parent            : Association to ConditionNodes;

    @title:       '{i18n>ConditionNodes_children}'
    children          : Composition of many ConditionNodes
                            on children.parent = $self;

    @title:       '{i18n>ConditionNodes_sequence}'
    @description: '{i18n>ConditionNodes_sequence_desc}'
    @assert.range: [0, 9999]
    sequence          : Integer default 0;

    @title:       '{i18n>ConditionNodes_type}'
    @description: '{i18n>ConditionNodes_type_desc}'
    @mandatory
    type              : NodeType not null;

    // -- Spécifique _GROUP ----------------------------------------------------

    @title:       '{i18n>ConditionNodes_combinator}'
    @description: '{i18n>ConditionNodes_combinator_desc}'
    combinator        : Combinator;

    // -- Spécifique _CONDITION ------------------------------------------------

    @title:       '{i18n>ConditionNodes_factField}'
    @description: '{i18n>ConditionNodes_factField_desc}'
    factField         : Association to FactFields;

    @title:       '{i18n>ConditionNodes_operator}'
    @description: '{i18n>ConditionNodes_operator_desc}'
    operator          : Operator;

    @title:       '{i18n>ConditionNodes_values}'
    @description: '{i18n>ConditionNodes_values_desc}'
    values            : Composition of many ConditionValues
                            on values.node = $self;

    // -- Spécifique _TRAVERSAL (STI complet, ADR-002) -------------------------

    @title:       '{i18n>ConditionNodes_traversalSource}'
    @description: '{i18n>ConditionNodes_traversalSource_desc}'
    traversalSource   : Association to FactSources;

    @title:       '{i18n>ConditionNodes_quantifier}'
    @description: '{i18n>ConditionNodes_quantifier_desc}'
    quantifier        : Quantifier;
}
