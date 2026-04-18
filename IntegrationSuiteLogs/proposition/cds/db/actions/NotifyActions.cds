/**
 * ============================================================================
 * NotifyActions — Sous-action CTI 1:1 pour type=_NOTIFY
 * ============================================================================
 *
 * Envoie une notification sur un canal externe :
 *   channel = 'SLACK' / 'EMAIL' / 'TEAMS' (libre, pas d'enum CDS car
 *             extensible côté handler Java)
 *   target  = '#channel-name' / 'user@domain.tld' / 'team-id'
 *   subject = sujet court
 *   template= corps du message (interpolation de placeholders MPL au runtime)
 *
 * `template` cap dur à 5000 chars — pas de LargeString (principe 100%
 * relationnel typé). Pour des contenus plus longs, exposer un service
 * template externe.
 * ============================================================================
 */

namespace rules;

using { cuid }               from '@sap/cds/common';
using { rules.RuleActions }  from './RuleActions';

@title:       '{i18n>NotifyActions}'
@description: '{i18n>NotifyActions_desc}'
@assert.unique: { byAction: [action] }   // garantit le 1:1 CTI au niveau DB
entity NotifyActions : cuid {

    @title:       '{i18n>NotifyActions_action}'
    @description: '{i18n>NotifyActions_action_desc}'
    @mandatory
    action          : Association to RuleActions not null;

    @title:       '{i18n>NotifyActions_channel}'
    @description: '{i18n>NotifyActions_channel_desc}'
    @assert.format: '^(SLACK|EMAIL|TEAMS)$'
    @mandatory
    channel         : String(20) not null;

    @title:       '{i18n>NotifyActions_target}'
    @description: '{i18n>NotifyActions_target_desc}'
    @mandatory
    target          : String(500) not null;

    @title:       '{i18n>NotifyActions_subject}'
    @description: '{i18n>NotifyActions_subject_desc}'
    subject         : String(200);

    @title:       '{i18n>NotifyActions_template}'
    @description: '{i18n>NotifyActions_template_desc}'
    template        : String(5000);

    @title:       '{i18n>NotifyActions_minimumSeverity}'
    @description: '{i18n>NotifyActions_minimumSeverity_desc}'
    minimumSeverity : String(10);
}
