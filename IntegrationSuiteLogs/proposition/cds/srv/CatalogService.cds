/**
 * ============================================================================
 * CatalogService — Lecture seule du catalogue (utilisateurs basiques)
 * ============================================================================
 *
 * Service public exposant en LECTURE le catalogue des sources et fields
 * évaluables. Permet aux utilisateurs basiques (UI rule builder) de découvrir
 * ce qui est disponible sans pouvoir le modifier.
 *
 * Pas d'accès aux Rules ni aux actions — réservé à AdminService.
 * Pas d'auth restrictive au MVP (catalogue lecture publique).
 * ============================================================================
 */

namespace rules.catalog;

using { rules.FactSources }  from '../db/catalogue/FactSources';
using { rules.FactFields }   from '../db/catalogue/FactFields';

@path:        '/catalog'
@title:       '{i18n>CatalogService}'
@description: '{i18n>CatalogService_desc}'
service CatalogService {

    @readonly
    @Capabilities: {
        InsertRestrictions: { Insertable: false },
        UpdateRestrictions: { Updatable: false  },
        DeleteRestrictions: { Deletable: false  },
        SearchRestrictions: { Searchable: true  }
    }
    entity FactSources as projection on rules.FactSources;

    @readonly
    @Capabilities: {
        InsertRestrictions: { Insertable: false },
        UpdateRestrictions: { Updatable: false  },
        DeleteRestrictions: { Deletable: false  },
        SearchRestrictions: { Searchable: true  }
    }
    entity FactFields  as projection on rules.FactFields;

    /**
     * Retourne tous les FactFields évaluables d'une source donnée
     * (raccourci utile pour les UI).
     */
    function getFieldsForSource(
        @title: '{i18n>function_getFieldsForSource_sourceName}'
        sourceName : String(100)
    ) returns array of FactFields;

    /**
     * Retourne l'arbre hiérarchique des FactSources accessibles depuis
     * une racine donnée (ex: 'MessageProcessingLogs').
     * Profondeur maximale paramétrable (default = 3).
     */
    function getSourceHierarchy(
        @title: '{i18n>function_getSourceHierarchy_rootName}'
        rootName : String(100),

        @title: '{i18n>function_getSourceHierarchy_maxDepth}'
        maxDepth : Integer
    ) returns array of FactSources;
}
