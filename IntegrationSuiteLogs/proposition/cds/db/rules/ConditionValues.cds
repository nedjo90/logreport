/**
 * ============================================================================
 * ConditionValues — Valeurs typées d'une CONDITION (aspect TypedValue)
 * ============================================================================
 *
 * Chaque ligne porte UNE valeur scalaire (cf. CHECK constraint
 * `ck_conditionvalues_one_value` en DDL post-deploy).
 *
 * Multi-valeurs (opérateurs `_IN`, `_NOT_IN`, `_BETWEEN`, `_NOT_BETWEEN`)
 * = plusieurs lignes ConditionValues liées au même node, ordonnées par
 * `sequence` :
 *   _IN / _NOT_IN          : N lignes (≥ 1)
 *   _BETWEEN / _NOT_BETWEEN: 2 lignes (low @ seq=0, high @ seq=1)
 *
 * Pour `_IS_NULL` / `_IS_NOT_NULL` : aucune ligne (opérateurs 0-aires).
 *
 * Aspect `TypedValue` réutilisé entre ConditionValues et EnrichActions
 * (cf. ADR-005, _common/aspects.cds).
 * ============================================================================
 */

namespace rules;

using { cuid }                  from '@sap/cds/common';
using { rules.TypedValue }      from '../_common/aspects';
using { rules.ConditionNodes }  from './ConditionNodes';

@title:       '{i18n>ConditionValues}'
@description: '{i18n>ConditionValues_desc}'
@cds.persistence.index: [
    { name: 'ix_conditionvalues_node', columns: ['node_ID', 'sequence'] }
]
entity ConditionValues : cuid, TypedValue {

    @title:       '{i18n>ConditionValues_node}'
    @description: '{i18n>ConditionValues_node_desc}'
    @mandatory
    node     : Association to ConditionNodes not null;

    @title:       '{i18n>ConditionValues_sequence}'
    @description: '{i18n>ConditionValues_sequence_desc}'
    @assert.range: [0, 9999]
    sequence : Integer default 0;
}
