using {rules.conditionnodes as cn} from '../db/Rules/ConditionNodes';
using {rules.conditionvalues as cv} from '../db/Rules/ConditionValues';
using {rules.factfields as ff} from '../db/Rules/FactFields';
using {rules.factsources as fs} from '../db/Rules/FactSources';
using {rules.rulesactions as ra} from '../db/Rules/RuleActions';
using {rules.rules as r} from '../db/Rules/Rules';
using {rules.traversalnodes as tn} from '../db/Rules/TraversalNodes';

service Admin {
    entity ConditionNodes  as projection on cn.ConditionNodes;
    entity ConditionValues as projection on cv.ConditionValues;
    entity FactFields      as projection on ff.FactFields;
    entity FactSources     as projection on fs.FactSources;
    entity EnrichActions   as projection on ra.EnrichActions;
    entity FilterActions   as projection on ra.FilterActions;
    entity NotifyActions   as projection on ra.NotifyActions;
    entity RuleActions     as projection on ra.RuleActions;
    entity TagActions      as projection on ra.TagActions;
    entity Rules           as projection on r.Rules;
    entity TraversalNodes  as projection on tn.TraversalNodes;
}
