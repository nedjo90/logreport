/**
 * ============================================================================
 * FactSources — Catalogue déclaratif des sources évaluables
 * ============================================================================
 *
 * Décrit chaque entité SAP IS sur laquelle des règles peuvent porter
 * (MessageProcessingLogs, Attachments, ErrorInformation, etc.).
 *
 * Clé naturelle = `name` (pas de surrogate cuid). Convention de nommage :
 * nom technique SAP IS au pluriel (ex: `MessageProcessingLogAttachments`).
 *
 * Hiérarchie auto-référentielle via `parentSource` :
 * - racine (parentSource IS NULL) = MPL
 * - enfants = sous-objets associés au MPL ou à un autre parent
 *
 * Le `expandPath` indique au CdsDataAdapter comment matérialiser cette source
 * dans le SELECT CAP (ex: `attachments`, `runs.runSteps`).
 *
 * Couplage soft avec les entités SAP IS externes : pas de FK formelle,
 * validation par boot check au démarrage Spring (invariants B1, B2).
 * ============================================================================
 */

namespace rules;

using { managed }                    from '@sap/cds/common';
using { rules.Cardinality }          from '../_common/enums';

@title:       '{i18n>FactSources}'
@description: '{i18n>FactSources_desc}'
@cds.search:  { name: true, label: true, description: true }
@cds.persistence.index: [
    { name: 'ix_factsources_parent', columns: ['parentSource_name'] }
]
entity FactSources : managed {

    @title:       '{i18n>FactSources_name}'
    @description: '{i18n>FactSources_name_desc}'
    @assert.format: '^[A-Z][A-Za-z0-9]+$'
    @mandatory
    key name        : String(100);

    @title:       '{i18n>FactSources_label}'
    @description: '{i18n>FactSources_label_desc}'
        label       : String(200);

    @title:       '{i18n>FactSources_description}'
    @description: '{i18n>FactSources_description_desc}'
        description : String(500);

    @title:       '{i18n>FactSources_cardinality}'
    @description: '{i18n>FactSources_cardinality_desc}'
    @mandatory
        cardinality : Cardinality not null;

    @title:       '{i18n>FactSources_parentSource}'
    @description: '{i18n>FactSources_parentSource_desc}'
        parentSource   : Association to FactSources;

    @title:       '{i18n>FactSources_parentKeyField}'
    @description: '{i18n>FactSources_parentKeyField_desc}'
        parentKeyField : String(100);

    @title:       '{i18n>FactSources_expandPath}'
    @description: '{i18n>FactSources_expandPath_desc}'
    @assert.format: '^[a-z][a-zA-Z0-9.]*$'
        expandPath     : String(200);

    @title:       '{i18n>FactSources_sequence}'
    @description: '{i18n>FactSources_sequence_desc}'
    @assert.range: [0, 9999]
        sequence       : Integer default 0;

    // -- Compositions inverse (utilisées pour la navigation OData) -----------

    @title:       '{i18n>FactSources_children}'
        children       : Composition of many FactSources
                            on children.parentSource = $self;

    @title:       '{i18n>FactSources_fields}'
        fields         : Composition of many FactFields
                            on fields.source = $self;
}

/**
 * Référence FactFields nécessaire pour la composition inverse `fields`.
 * Définie ici pour éviter la dépendance circulaire à la compilation.
 */
using { rules.FactFields } from './FactFields';
