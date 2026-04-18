/**
 * ============================================================================
 * FactFields — Catalogue des fields évaluables
 * ============================================================================
 *
 * Référentiel des couples `(source, field)` sur lesquels les règles peuvent
 * porter. Ex: `(MessageProcessingLogs, Status)`, `(Attachments, Name)`.
 *
 * Clé composite naturelle `(source.name, field)` matérialisée par CAP en
 * deux colonnes `source_name VARCHAR(100)` + `field VARCHAR(100)`. Pas de
 * surrogate cuid : la paire métier EST la clé.
 *
 * Le `valueType` dicte la colonne `*Value` à utiliser dans ConditionValues
 * et EnrichActions (cohérence vérifiée par invariant H5).
 *
 * Catalogue ouvert au MVP (CRUD libre via OData), restriction par rôle
 * reportée à une passe sécurité dédiée.
 * ============================================================================
 */

namespace rules;

using { managed }            from '@sap/cds/common';
using { rules.ValueType }    from '../_common/enums';
using { rules.FactSources }  from './FactSources';

@title:       '{i18n>FactFields}'
@description: '{i18n>FactFields_desc}'
@cds.search:  { field: true, label: true, description: true }
@cds.persistence.index: [
    { name: 'ix_factfields_source', columns: ['source_name'] }
]
entity FactFields : managed {

    @title:       '{i18n>FactFields_source}'
    @description: '{i18n>FactFields_source_desc}'
    @mandatory
    key source     : Association to FactSources not null;

    @title:       '{i18n>FactFields_field}'
    @description: '{i18n>FactFields_field_desc}'
    @assert.format: '^[A-Za-z][A-Za-z0-9_]*$'
    @mandatory
    key field      : String(100);

    @title:       '{i18n>FactFields_valueType}'
    @description: '{i18n>FactFields_valueType_desc}'
    @mandatory
        valueType  : ValueType not null;

    @title:       '{i18n>FactFields_label}'
    @description: '{i18n>FactFields_label_desc}'
        label      : String(200);

    @title:       '{i18n>FactFields_description}'
    @description: '{i18n>FactFields_description_desc}'
        description : String(500);

    @title:       '{i18n>FactFields_nullable}'
    @description: '{i18n>FactFields_nullable_desc}'
        nullable   : Boolean default true;

    @title:       '{i18n>FactFields_sequence}'
    @description: '{i18n>FactFields_sequence_desc}'
    @assert.range: [0, 9999]
        sequence   : Integer default 0;
}
