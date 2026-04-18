namespace rules.enum;

type ValueType    : String(15) enum {
    _STRING;
    _INTEGER;
    _DECIMAL;
    _BOOLEAN;
    _DATE;
    _TIME;
    _TIMESTAMP;
}

type EntityStatus : String(10) enum {
    _DRAFT;
    _ACTIVE;
    _INACTIVE;
}

type NodeType     : String(10) enum {
    _GROUP; // combinateur logique (AND/OR) avec enfants
    _CONDITION; // feuille : factField + operator + values
    _TRAVERSAL; // itération sur une collection 1:n (sous-type CTI)
}

type Combinator   : String(5) enum {
    _AND;
    _OR;
}

type Cardinality  : String(5) enum {
    _ONE; // 1:1 — accès plat (join direct)
    _MANY; // 1:n — nécessite TraversalNode + quantifier
}

type Quantifier   : String(5) enum {
    _ANY; // ∃ : au moins un élément matche le sous-arbre
    _ALL; // ∀ : tous les éléments matchent
    _NONE; // ¬∃ : aucun élément ne matche
}

type Operator     : String(15) enum {
    _EQ;
    _NE;
    _GT;
    _GTE;
    _LT;
    _LTE;
    _CONTAINS;
    _STARTS_WITH;
    _ENDS_WITH;
    _IN;
    _NOT_IN;
    _BETWEEN;
    _NOT_BETWEEN;
    _IS_NULL;
    _IS_NOT_NULL;
}

type ActionType   : String(15) enum {
    _TAG;
    _NOTIFY;
    _FILTER;
    _ENRICH;
}
