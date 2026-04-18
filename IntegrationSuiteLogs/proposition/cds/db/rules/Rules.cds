/**
 * ============================================================================
 * Rules — Racine d'une règle Easy Rules
 * ============================================================================
 *
 * Une rule = un nom + une priorité + un statut + un arbre de conditions
 * (ConditionNodes) + une liste d'actions (RuleActions).
 *
 * Pas de colonne `rootNode` (cf. ADR-004) : la racine est définie comme
 * l'unique ConditionNode avec `parent_ID IS NULL` appartenant à cette rule.
 * Garantie d'unicité par index partiel UNIQUE en DB
 * (cf. migrations/post-deploy.sql).
 *
 * `priority` ASC — sémantique Easy Rules native : 1 évalué avant 100.
 *
 * `@odata.draft.enabled` active le mode draft Fiori : les utilisateurs
 * peuvent éditer une rule sans la publier immédiatement, et activer
 * (status _ACTIVE) en une étape séparée après validation.
 * ============================================================================
 */

namespace rules;

using { cuid, managed }         from '@sap/cds/common';
using { rules.EntityStatus }    from '../_common/enums';
using { rules.ConditionNodes }  from './ConditionNodes';
using { rules.RuleActions }     from '../actions/RuleActions';

@title:                 '{i18n>Rules}'
@description:           '{i18n>Rules_desc}'
@cds.search:            { name: true, description: true }
@odata.draft.enabled
@assert.unique:         { byName: [name] }
@cds.persistence.index: [
    { name: 'ix_rules_status_priority', columns: ['status', 'priority'] }
]
entity Rules : cuid, managed {

    @title:       '{i18n>Rules_name}'
    @description: '{i18n>Rules_name_desc}'
    @assert.format: '^[A-Za-z][A-Za-z0-9_-]{0,99}$'
    @mandatory
    name        : String(100) not null;

    @title:       '{i18n>Rules_description}'
    @description: '{i18n>Rules_description_desc}'
    description : String(500);

    @title:       '{i18n>Rules_priority}'
    @description: '{i18n>Rules_priority_desc}'
    @assert.range: [1, 99999]
    priority    : Integer default 100;

    @title:       '{i18n>Rules_status}'
    @description: '{i18n>Rules_status_desc}'
    @mandatory
    status      : EntityStatus default '_DRAFT' not null;

    // -- Compositions ---------------------------------------------------------

    @title:       '{i18n>Rules_nodes}'
    @description: '{i18n>Rules_nodes_desc}'
    nodes       : Composition of many ConditionNodes
                      on nodes.rule = $self;

    @title:       '{i18n>Rules_actions}'
    @description: '{i18n>Rules_actions_desc}'
    actions     : Composition of many RuleActions
                      on actions.rule = $self;
}
