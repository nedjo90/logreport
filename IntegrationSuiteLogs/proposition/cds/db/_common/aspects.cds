/**
 * ============================================================================
 * Aspects CDS partagés
 * ============================================================================
 *
 * Mixins réutilisables entre plusieurs entités. Évite la duplication de
 * groupes de colonnes structurellement identiques.
 * ============================================================================
 */

namespace rules;

/**
 * Aspect TypedValue — 7 colonnes typées polymorphes (ADR-005).
 *
 * Utilisé par ConditionValues et EnrichActions. Garantie applicative :
 * exactement 1 colonne *Value est non-null par ligne, dictée par le
 * `valueType` du FactField associé (invariant H5).
 *
 * La contrainte "exactement 1 non-null" est appliquée :
 * - Logiquement : invariant Java (handler @Before CREATE/UPDATE)
 * - Matériellement : CHECK constraint en DB (cf. migrations/post-deploy.sql)
 *
 * Pour _IS_NULL et _IS_NOT_NULL : aucune ligne ConditionValues n'est créée
 * (opérateurs 0-aires).
 */
@title:       '{i18n>TypedValue}'
@description: '{i18n>TypedValue_desc}'
aspect TypedValue {
    @title:       '{i18n>TypedValue_stringValue}'
    @description: '{i18n>TypedValue_stringValue_desc}'
    stringValue    : String(500);

    @title:       '{i18n>TypedValue_integerValue}'
    @description: '{i18n>TypedValue_integerValue_desc}'
    integerValue   : Integer64;

    @title:       '{i18n>TypedValue_decimalValue}'
    @description: '{i18n>TypedValue_decimalValue_desc}'
    decimalValue   : Decimal(30, 10);

    @title:       '{i18n>TypedValue_booleanValue}'
    @description: '{i18n>TypedValue_booleanValue_desc}'
    booleanValue   : Boolean;

    @title:       '{i18n>TypedValue_dateValue}'
    @description: '{i18n>TypedValue_dateValue_desc}'
    dateValue      : Date;

    @title:       '{i18n>TypedValue_timeValue}'
    @description: '{i18n>TypedValue_timeValue_desc}'
    timeValue      : Time;

    @title:       '{i18n>TypedValue_timestampValue}'
    @description: '{i18n>TypedValue_timestampValue_desc}'
    timestampValue : Timestamp;
}
