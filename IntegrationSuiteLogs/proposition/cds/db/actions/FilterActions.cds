/**
 * ============================================================================
 * FilterActions — Sous-action CTI 1:1 pour type=_FILTER
 * ============================================================================
 *
 * Inclut ou exclut le MPL d'une vue filtrée (ex: dashboard "MPL réussis
 * uniquement"). Utile pour faire de la "negative tagging" — montrer/cacher
 * sans modifier le MPL.
 *
 * `behaviour` est un enum string libre pour rester simple. Pourrait devenir
 * un enum CDS si d'autres comportements émergent (`HIGHLIGHT`, `PIN`...).
 * ============================================================================
 */

namespace rules;

using { cuid }               from '@sap/cds/common';
using { rules.RuleActions }  from './RuleActions';

@title:       '{i18n>FilterActions}'
@description: '{i18n>FilterActions_desc}'
@assert.unique: { byAction: [action] }   // garantit le 1:1 CTI au niveau DB
entity FilterActions : cuid {

    @title:       '{i18n>FilterActions_action}'
    @description: '{i18n>FilterActions_action_desc}'
    @mandatory
    action    : Association to RuleActions not null;

    @title:       '{i18n>FilterActions_behaviour}'
    @description: '{i18n>FilterActions_behaviour_desc}'
    @assert.format: '^(INCLUDE|EXCLUDE)$'
    @mandatory
    behaviour : String(10) not null;
}
