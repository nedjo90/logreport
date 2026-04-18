/**
 * ============================================================================
 * RuleActions — Base polymorphique des actions (CTI 1:1, ADR-003)
 * ============================================================================
 *
 * Table parent porteuse du discriminator `type`. Chaque ligne RuleActions
 * a EXACTEMENT UNE sous-action liée 1:1 dans la table CTI correspondante :
 *
 *   type=_TAG    ⇒ TagActions
 *   type=_NOTIFY ⇒ NotifyActions
 *   type=_FILTER ⇒ FilterActions
 *   type=_ENRICH ⇒ EnrichActions
 *
 * Garantie 1:1 par UNIQUE sur `action_ID` dans chaque sous-table
 * (cf. invariant H8 + contrainte D3).
 *
 * Les actions sont exécutées dans l'ordre `sequence` ASC par
 * ActionDispatcher, après match de la condition de la rule.
 * ============================================================================
 */

namespace rules;

using { cuid }              from '@sap/cds/common';
using { rules.ActionType }  from '../_common/enums';
using { rules.Rules }       from '../rules/Rules';
using { rules.TagActions }    from './TagActions';
using { rules.NotifyActions } from './NotifyActions';
using { rules.FilterActions } from './FilterActions';
using { rules.EnrichActions } from './EnrichActions';

@title:       '{i18n>RuleActions}'
@description: '{i18n>RuleActions_desc}'
@cds.persistence.index: [
    { name: 'ix_ruleactions_rule_seq', columns: ['rule_ID', 'sequence'] }
]
entity RuleActions : cuid {

    @title:       '{i18n>RuleActions_rule}'
    @description: '{i18n>RuleActions_rule_desc}'
    @mandatory
    rule     : Association to Rules not null;

    @title:       '{i18n>RuleActions_type}'
    @description: '{i18n>RuleActions_type_desc}'
    @mandatory
    type     : ActionType not null;

    @title:       '{i18n>RuleActions_sequence}'
    @description: '{i18n>RuleActions_sequence_desc}'
    @assert.range: [0, 9999]
    sequence : Integer default 0;

    @title:       '{i18n>RuleActions_enabled}'
    @description: '{i18n>RuleActions_enabled_desc}'
    enabled  : Boolean default true;

    // -- Compositions 1:1 vers les sous-types CTI -----------------------------

    @title:       '{i18n>RuleActions_tag}'
    tag      : Composition of one TagActions
                   on tag.action = $self;

    @title:       '{i18n>RuleActions_notify}'
    notify   : Composition of one NotifyActions
                   on notify.action = $self;

    @title:       '{i18n>RuleActions_filter}'
    filter   : Composition of one FilterActions
                   on filter.action = $self;

    @title:       '{i18n>RuleActions_enrich}'
    enrich   : Composition of one EnrichActions
                   on enrich.action = $self;
}
