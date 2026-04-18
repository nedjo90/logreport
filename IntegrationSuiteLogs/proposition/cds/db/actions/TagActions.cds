/**
 * ============================================================================
 * TagActions — Sous-action CTI 1:1 pour type=_TAG
 * ============================================================================
 *
 * Appose un libellé visuel (tag) sur le MPL matché.
 * Couleur optionnelle au format `#RRGGBB` (validée par CHECK constraint
 * en DDL post-deploy).
 * ============================================================================
 */

namespace rules;

using { cuid }               from '@sap/cds/common';
using { rules.RuleActions }  from './RuleActions';

@title:       '{i18n>TagActions}'
@description: '{i18n>TagActions_desc}'
@assert.unique: { byAction: [action] }   // garantit le 1:1 CTI au niveau DB
entity TagActions : cuid {

    @title:       '{i18n>TagActions_action}'
    @description: '{i18n>TagActions_action_desc}'
    @mandatory
    action : Association to RuleActions not null;

    @title:       '{i18n>TagActions_tag}'
    @description: '{i18n>TagActions_tag_desc}'
    @assert.format: '^[A-Za-z][A-Za-z0-9_-]{0,99}$'
    @mandatory
    tag    : String(100) not null;

    @title:       '{i18n>TagActions_color}'
    @description: '{i18n>TagActions_color_desc}'
    @assert.format: '^#[0-9A-Fa-f]{6}$'
    color  : String(7);
}
