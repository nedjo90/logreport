using {managed} from '@sap/cds/common';
using {rules.enum.ValueType} from './Enum';
using {rules.factsources.FactSources} from './FactSources';

namespace rules.factfields;

entity FactFields : managed {
    key source      : Association to FactSources; // matérialisé en source_name
    key field       : String(100); // nom CAP du field
        valueType   : ValueType;
        label       : String(200);
        description : String(500);
        nullable    : Boolean default true;
        sequence    : Integer default 0;
}
