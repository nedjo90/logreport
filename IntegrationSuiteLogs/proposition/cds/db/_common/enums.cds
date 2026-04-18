/**
 * ============================================================================
 * Énumérations partagées du Rules Engine
 * ============================================================================
 *
 * Toutes les valeurs sont préfixées `_` (cf. ADR-001) pour éviter les
 * collisions avec les types natifs CDS (`STRING`, `INTEGER`, `BOOLEAN`...)
 * et les mots réservés SQL/OData (`AND`, `OR`, `IN`, `BETWEEN`, `IS_NULL`...).
 *
 * IMPORTANT — quand on utilise une de ces valeurs comme `default`, toujours
 * inclure le préfixe : `default '_DRAFT'`, JAMAIS `default 'DRAFT'`.
 * ============================================================================
 */

namespace rules;

/**
 * Type SQL d'une valeur stockée dans une condition ou un enrichissement.
 * Détermine quelle colonne *Value de l'aspect TypedValue doit être renseignée.
 */
@title:       '{i18n>ValueType}'
@description: '{i18n>ValueType_desc}'
type ValueType : String(15) enum {
    _STRING;        // String(500) → stringValue
    _INTEGER;       // Integer64 → integerValue
    _DECIMAL;       // Decimal(30,10) → decimalValue
    _BOOLEAN;       // Boolean → booleanValue
    _DATE;          // Date → dateValue
    _TIME;          // Time → timeValue
    _TIMESTAMP;     // Timestamp → timestampValue
}

/**
 * Statut du cycle de vie d'une entité éditable (Rules notamment).
 * Seules les entités ACTIVE sont chargées par le runtime Easy Rules.
 */
@title:       '{i18n>EntityStatus}'
@description: '{i18n>EntityStatus_desc}'
type EntityStatus : String(10) enum {
    _DRAFT;         // brouillon, non chargée par le runtime
    _ACTIVE;        // active et évaluée
    _INACTIVE;      // désactivée explicitement
}

/**
 * Type discriminator d'un nœud d'arbre de conditions (STI complet, ADR-002).
 * Détermine quelles colonnes spécifiques de ConditionNodes sont renseignées.
 */
@title:       '{i18n>NodeType}'
@description: '{i18n>NodeType_desc}'
type NodeType : String(10) enum {
    _GROUP;         // combinateur logique (AND/OR) avec children
    _CONDITION;     // feuille évaluable : factField + operator + values
    _TRAVERSAL;     // itération sur une collection 1:n + quantifier
}

/**
 * Combinateur logique d'un GROUP.
 */
@title:       '{i18n>Combinator}'
@description: '{i18n>Combinator_desc}'
type Combinator : String(5) enum {
    _AND;           // tous les children doivent matcher
    _OR;            // au moins un child doit matcher
}

/**
 * Cardinalité d'une FactSource vis-à-vis de son parent.
 * Détermine si un TRAVERSAL est requis pour évaluer.
 */
@title:       '{i18n>Cardinality}'
@description: '{i18n>Cardinality_desc}'
type Cardinality : String(5) enum {
    _ONE;           // 1:1 (accès plat, jointure directe)
    _MANY;          // 1:n (nécessite un TRAVERSAL pour évaluer)
}

/**
 * Quantifier d'agrégation des résultats d'un TRAVERSAL.
 */
@title:       '{i18n>Quantifier}'
@description: '{i18n>Quantifier_desc}'
type Quantifier : String(5) enum {
    _ANY;           // au moins un élément matche le sous-arbre
    _ALL;           // tous les éléments matchent
    _NONE;          // aucun élément ne matche
}

/**
 * Opérateur de comparaison d'une CONDITION.
 * Le nombre de ConditionValues attendu varie selon l'opérateur.
 */
@title:       '{i18n>Operator}'
@description: '{i18n>Operator_desc}'
type Operator : String(15) enum {
    _EQ;            // égalité — 1 valeur
    _NE;            // différence — 1 valeur
    _GT;            // strictement supérieur — 1 valeur
    _GTE;           // supérieur ou égal — 1 valeur
    _LT;            // strictement inférieur — 1 valeur
    _LTE;           // inférieur ou égal — 1 valeur
    _CONTAINS;      // sous-chaîne — 1 valeur (string)
    _STARTS_WITH;   // préfixe — 1 valeur (string)
    _ENDS_WITH;     // suffixe — 1 valeur (string)
    _IN;            // appartenance — N valeurs
    _NOT_IN;        // non-appartenance — N valeurs
    _BETWEEN;       // bornes inclusives — 2 valeurs (low @ seq 0, high @ seq 1)
    _NOT_BETWEEN;   // hors bornes — 2 valeurs
    _IS_NULL;       // valeur ou parent absent — 0 valeur
    _IS_NOT_NULL;   // valeur présente — 0 valeur
}

/**
 * Type discriminator d'une RuleAction (CTI 1:1, ADR-003).
 * Détermine quelle sous-table CTI contient la sous-action correspondante.
 */
@title:       '{i18n>ActionType}'
@description: '{i18n>ActionType_desc}'
type ActionType : String(15) enum {
    _TAG;           // apposer un libellé sur le MPL
    _NOTIFY;        // notifier un canal externe (Slack/Email/Teams)
    _FILTER;        // inclure/exclure d'une vue filtrée
    _ENRICH;        // écrire une valeur sur un FactField cible
}
