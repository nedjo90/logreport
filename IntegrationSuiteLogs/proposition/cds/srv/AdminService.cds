/**
 * ============================================================================
 * AdminService — CRUD complet pour administration des règles
 * ============================================================================
 *
 * Service exposé pour les administrateurs : création, édition, activation
 * des rules, gestion du catalogue (FactSources, FactFields), édition des
 * actions.
 *
 * Mode draft Fiori actif sur Rules (cf. @odata.draft.enabled dans Rules.cds) :
 * permet l'édition asynchrone et la validation séparée de l'activation.
 *
 * Sécurité : @restrict commenté pour MVP (cf. ADR — auth reportée).
 * À activer en production avec rôle 'RuleAdmin'.
 * ============================================================================
 */

namespace rules.admin;

using { rules } from '../db/_common/enums';
using { rules.FactSources }     from '../db/catalogue/FactSources';
using { rules.FactFields }      from '../db/catalogue/FactFields';
using { rules.Rules }           from '../db/rules/Rules';
using { rules.ConditionNodes }  from '../db/rules/ConditionNodes';
using { rules.ConditionValues } from '../db/rules/ConditionValues';
using { rules.RuleActions }     from '../db/actions/RuleActions';
using { rules.TagActions }      from '../db/actions/TagActions';
using { rules.NotifyActions }   from '../db/actions/NotifyActions';
using { rules.FilterActions }   from '../db/actions/FilterActions';
using { rules.EnrichActions }   from '../db/actions/EnrichActions';

@path:    '/admin'
@title:   '{i18n>AdminService}'
@description: '{i18n>AdminService_desc}'
// @requires: 'RuleAdmin'   // activer en prod
service AdminService {

    // -- Catalogue (lecture+écriture par admin) -------------------------------

    @Capabilities: {
        InsertRestrictions: { Insertable: true  },
        UpdateRestrictions: { Updatable: true   },
        DeleteRestrictions: { Deletable: true   },
        SearchRestrictions: { Searchable: true  }
    }
    entity FactSources    as projection on rules.FactSources;

    @Capabilities: {
        InsertRestrictions: { Insertable: true  },
        UpdateRestrictions: { Updatable: true   },
        DeleteRestrictions: { Deletable: true   },
        SearchRestrictions: { Searchable: true  }
    }
    entity FactFields     as projection on rules.FactFields;

    // -- Définition des rules (mode draft Fiori) ------------------------------

    @Capabilities: {
        InsertRestrictions: { Insertable: true  },
        UpdateRestrictions: { Updatable: true   },
        DeleteRestrictions: { Deletable: true   },
        SearchRestrictions: { Searchable: true  }
    }
    entity Rules          as projection on rules.Rules actions {

        /**
         * Activer une rule (passage _DRAFT|_INACTIVE → _ACTIVE).
         * Déclenche la validation complète des invariants H1-H15.
         */
        @cds.odata.bindingparameter.name: '_it'
        action activate()   returns Rules;

        /**
         * Désactiver une rule (passage _ACTIVE → _INACTIVE).
         * La rule reste en DB mais n'est plus chargée par RuleLoader.
         */
        @cds.odata.bindingparameter.name: '_it'
        action deactivate() returns Rules;

        /**
         * Cloner une rule (toute la sous-arborescence + actions).
         * Le clone est créé en _DRAFT avec un nom suffixé '_copy'.
         */
        @cds.odata.bindingparameter.name: '_it'
        action clone(
            @title: '{i18n>action_clone_newName}'
            newName : String(100)
        ) returns Rules;
    };

    // -- Sous-entités exposées pour navigation/édition fine -------------------

    entity ConditionNodes  as projection on rules.ConditionNodes;
    entity ConditionValues as projection on rules.ConditionValues;
    entity RuleActions     as projection on rules.RuleActions;
    entity TagActions      as projection on rules.TagActions;
    entity NotifyActions   as projection on rules.NotifyActions;
    entity FilterActions   as projection on rules.FilterActions;
    entity EnrichActions   as projection on rules.EnrichActions;

    // -- Énumérations exposées pour les value helps Fiori ---------------------

    type ValueType    : rules.ValueType;
    type EntityStatus : rules.EntityStatus;
    type NodeType     : rules.NodeType;
    type Combinator   : rules.Combinator;
    type Cardinality  : rules.Cardinality;
    type Quantifier   : rules.Quantifier;
    type Operator     : rules.Operator;
    type ActionType   : rules.ActionType;
}
