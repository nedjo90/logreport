using {cuid} from '@sap/cds/common';
using {rules.conditionnodes.ConditionNodes} from './ConditionNodes';

namespace rules.conditionvalues;

entity ConditionValues : cuid {
    node           : Association to ConditionNodes;
    sequence       : Integer default 0;

    stringValue    : String(500);
    integerValue   : Integer64;
    decimalValue   : Decimal(30, 10);
    booleanValue   : Boolean;
    dateValue      : Date;
    timeValue      : Time;
    timestampValue : Timestamp;
}
