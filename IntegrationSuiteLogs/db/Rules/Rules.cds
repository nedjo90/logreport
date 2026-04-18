using {
    cuid,
    managed
} from '@sap/cds/common';
using {rules.enum.EntityStatus} from './Enum';
using {rules.conditionnodes.ConditionNodes} from './ConditionNodes';
using {rules.rulesactions.RuleActions} from './RuleActions';


namespace rules.rules;

@assert.unique: {byName: [name]}
entity Rules : cuid, managed {
    name        : String(100);
    description : String(500);

    priority    : Integer default 100; // Easy Rules ASC (1 = first)
    status      : EntityStatus default 'DRAFT';

    // Pattern "exactly one root" : la racine est pointée explicitement.
    // Setté par @Before(CREATE) handler après résolution du deep-insert.
    rootNode    : Association to ConditionNodes;

    nodes       : Composition of many ConditionNodes
                      on nodes.rule = $self;
    actions     : Composition of many RuleActions
                      on actions.rule = $self;
}
