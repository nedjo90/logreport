/**
 * ============================================================================
 * EnrichActions — Sous-action CTI 1:1 pour type=_ENRICH
 * ============================================================================
 *
 * Écrit une valeur littérale sur un FactField cible (ex: positionner
 * `MPL.CustomStatus = 'NeedsManualReview'` sur les MPL matchés).
 *
 * Aspect `TypedValue` réutilisé (cf. ADR-005) : la colonne `*Value` à
 * remplir est dictée par `targetFactField.valueType` (invariant H5).
 * Une seule colonne `*Value` non-null par ligne (CHECK constraint en
 * DDL post-deploy).
 *
 * Statique au MVP : la valeur écrite est littérale, pas de bind d'élément
 * issu d'un TRAVERSAL. Extension future via pattern `FIND ... USE`.
 * ============================================================================
 */

namespace rules;

using { cuid }               from '@sap/cds/common';
using { rules.TypedValue }   from '../_common/aspects';
using { rules.RuleActions }  from './RuleActions';
using { rules.FactFields }   from '../catalogue/FactFields';

@title:       '{i18n>EnrichActions}'
@description: '{i18n>EnrichActions_desc}'
@assert.unique: { byAction: [action] }   // garantit le 1:1 CTI au niveau DB
@cds.persistence.index: [
    { name: 'ix_enrichactions_target', columns: ['targetFactField_source_name', 'targetFactField_field'] }
]
entity EnrichActions : cuid, TypedValue {

    @title:       '{i18n>EnrichActions_action}'
    @description: '{i18n>EnrichActions_action_desc}'
    @mandatory
    action          : Association to RuleActions not null;

    @title:       '{i18n>EnrichActions_targetFactField}'
    @description: '{i18n>EnrichActions_targetFactField_desc}'
    @mandatory
    targetFactField : Association to FactFields not null;
}
