/**
 * ============================================================================
 * RuntimeService — Actions runtime (évaluation, dry-run, status)
 * ============================================================================
 *
 * Service exposant les opérations qui font tourner le moteur Easy Rules
 * sur des MPL réels ou simulés.
 *
 * - `evaluateForMpl(messageGuid)` : exécute toutes les rules _ACTIVE sur
 *   un MPL identifié et retourne le rapport d'évaluation
 * - `dryRunForMpl(messageGuid, ruleId)` : évalue UNE rule sans exécuter
 *   les actions (utile pour tester une rule en _DRAFT)
 * - `validateRule(ruleId)` : vérifie tous les invariants H1-H15 sur une
 *   rule (utile avant activation)
 * - `getEngineStatus()` : retourne l'état du moteur (nb rules chargées,
 *   dernière évaluation, métriques)
 *
 * Aucune entité persistée exposée — uniquement des actions/functions.
 * ============================================================================
 */

namespace rules.runtime;

@path:        '/runtime'
@title:       '{i18n>RuntimeService}'
@description: '{i18n>RuntimeService_desc}'
service RuntimeService {

    /**
     * Évalue toutes les rules _ACTIVE sur un MPL donné.
     * Charge le MPL depuis SAP IS via CdsDataAdapter.
     * Exécute les actions des rules matchées dans l'ordre priority ASC.
     */
    action evaluateForMpl(
        @title: '{i18n>action_evaluateForMpl_messageGuid}'
        messageGuid : String(36)
    ) returns EvaluationReport;

    /**
     * Évalue UNE rule sur un MPL SANS exécuter les actions (dry-run).
     * Permet de tester une rule en _DRAFT avant de l'activer.
     */
    action dryRunForMpl(
        @title: '{i18n>action_dryRunForMpl_messageGuid}'
        messageGuid : String(36),

        @title: '{i18n>action_dryRunForMpl_ruleId}'
        ruleId      : String(36)
    ) returns DryRunReport;

    /**
     * Vérifie tous les invariants H1-H15 sur une rule.
     * À appeler avant activation pour détecter les incohérences.
     */
    action validateRule(
        @title: '{i18n>action_validateRule_ruleId}'
        ruleId : String(36)
    ) returns ValidationReport;

    /**
     * Recharge le moteur (re-fetch des rules _ACTIVE depuis la DB).
     * À appeler après import/migration de rules en bulk.
     */
    action reloadEngine() returns EngineStatus;

    /**
     * Retourne l'état du moteur : rules chargées, dernière éval, métriques.
     */
    function getEngineStatus() returns EngineStatus;

    // -- Types de retour ------------------------------------------------------

    type EvaluationReport {
        messageGuid     : String(36);
        evaluatedAt     : Timestamp;
        rulesEvaluated  : Integer;
        rulesMatched    : Integer;
        actionsExecuted : Integer;
        details         : array of RuleEvaluation;
    }

    type RuleEvaluation {
        ruleId          : String(36);
        ruleName        : String(100);
        priority        : Integer;
        matched         : Boolean;
        actionsExecuted : Integer;
        errorMessage    : String(500);  // populé si erreur
    }

    type DryRunReport {
        messageGuid  : String(36);
        ruleId       : String(36);
        ruleName     : String(100);
        matched      : Boolean;
        actionsThatWouldRun : Integer;
        explanation  : String(2000);    // trace de l'évaluation node par node
    }

    type ValidationReport {
        ruleId         : String(36);
        ruleName       : String(100);
        valid          : Boolean;
        violations     : array of InvariantViolation;
    }

    type InvariantViolation {
        invariantCode : String(10);     // ex: 'H1', 'H7'
        nodeId        : String(36);     // node concerné (ou null si rule)
        message       : String(500);
    }

    type EngineStatus {
        rulesLoaded         : Integer;
        rulesActive         : Integer;
        lastEvaluationAt    : Timestamp;
        avgEvaluationTimeMs : Decimal(10, 3);
        bootCheckPassed     : Boolean;
    }
}
