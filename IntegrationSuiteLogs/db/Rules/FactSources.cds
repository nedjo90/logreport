using {managed} from '@sap/cds/common';
using {rules.enum.Cardinality} from './Enum';

namespace rules.factsources;

@assert.unique: {byName: [name]}
entity FactSources : managed {
    key name           : String(100); // ex: 'MessageProcessingLogs'
        label          : String(200);
        description    : String(500);
        cardinality    : Cardinality; // ONE (1:1) ou MANY (1:n) vis-à-vis du parent

        // Hiérarchie source : null pour la racine MPL
        parentSource   : Association to FactSources;
        parentKeyField : String(100); // null si embedded sur le parent (ex: IntegrationArtifact)

        // Indique au runtime CAP comment matérialiser cette source par expand()
        // Path CAP relatif à la racine MPL (ex: 'attachments', 'errorInformation')
        // Null pour la racine elle-même.
        expandPath     : String;

        sequence       : Integer default 0; // ordre d'affichage front
}
