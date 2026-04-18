using {cuid} from '@sap/cds/common';
using {rules.enum.Quantifier} from './Enum';
using {rules.factsources.FactSources} from './FactSources';
using {rules.conditionnodes.ConditionNodes} from './ConditionNodes';


namespace rules.traversalnodes;

entity TraversalNodes : cuid {
    node            : Association to ConditionNodes; // 1:1 vers le parent STI
    traversalSource : Association to FactSources; // doit avoir cardinality=MANY
    quantifier      : Quantifier; // ANY | ALL | NONE
}
