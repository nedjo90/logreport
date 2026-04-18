using {cuid} from '@sap/cds/common';
using {
    rules.enum.NodeType,
    rules.enum.Combinator,
    rules.enum.Operator
} from './Enum';
using {rules.rules.Rules} from './Rules';
using {rules.factfields.FactFields} from './FactFields';
using {rules.conditionvalues.ConditionValues} from './ConditionValues';
using {rules.traversalnodes.TraversalNodes} from './TraversalNodes';


namespace rules.conditionnodes;


@assert.unique: {siblingOrder: [
    parent,
    sequence
]}
entity ConditionNodes : cuid {
    sequence   : Integer default 0;

    type       : NodeType; // GROUP | CONDITION | TRAVERSAL

    // -- Spécifique GROUP --
    combinator : Combinator;

    // -- Spécifique CONDITION --
    factField  : Association to FactFields; // FK composite (source, field)
    operator   : Operator;
    values     : Composition of many ConditionValues
                     on values.node = $self;

    // -- Spécifique TRAVERSAL : extension dans TraversalNodes (CTI 1:1) --
    traversal  : Composition of one TraversalNodes
                     on traversal.node = $self;
    rule       : Association to Rules;
    parent     : Association to ConditionNodes;
    children   : Composition of many ConditionNodes
                     on children.parent = $self;
}
