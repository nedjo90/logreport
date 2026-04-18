using {cuid} from '@sap/cds/common';
using {rules.enum.ActionType} from './Enum';
using {rules.rules.Rules} from './Rules';
using {rules.factfields.FactFields} from './FactFields';

namespace rules.rulesactions;

entity RuleActions : cuid {
    rule     : Association to Rules;
    type     : ActionType; // TAG | NOTIFY | FILTER | ENRICH
    sequence : Integer default 0;
    enabled  : Boolean default true;

    // Compositions 1:1 vers les sous-types CTI (au plus un non-null par ligne)
    tag      : Composition of one TagActions
                   on tag.action = $self;
    notify   : Composition of one NotifyActions
                   on notify.action = $self;
    filter   : Composition of one FilterActions
                   on filter.action = $self;
    enrich   : Composition of one EnrichActions
                   on enrich.action = $self;
}

entity TagActions : cuid {
    action : Association to RuleActions; // 1:1
    tag    : String(100);
    color  : String(7); // '#RRGGBB' optionnel
}

entity NotifyActions : cuid {
    action          : Association to RuleActions;
    channel         : String(20); // 'SLACK' | 'EMAIL' | 'TEAMS'
    target          : String(500); // '#alerts' | 'ops@x.fr'
    subject         : String(200);
    template        : String(5000); // cap dur, pas de LargeString
    minimumSeverity : String(10);
}

entity FilterActions : cuid {
    action    : Association to RuleActions;
    behaviour : String(10); // 'INCLUDE' | 'EXCLUDE'
}

entity EnrichActions : cuid {
    action          : Association to RuleActions;
    targetFactField : Association to FactFields; // field cible de l'enrichissement

    stringValue     : String(500);
    integerValue    : Integer64;
    decimalValue    : Decimal(30, 10);
    booleanValue    : Boolean;
    dateValue       : Date;
    timeValue       : Time;
    timestampValue  : Timestamp;
}
