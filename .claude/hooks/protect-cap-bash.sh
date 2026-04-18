#!/usr/bin/env bash
# ============================================================================
# protect-cap-bash.sh
# ----------------------------------------------------------------------------
# Hook PreToolUse / matcher=Bash :
#
# Force un prompt de confirmation ("ask") quand une commande Bash :
#   1. mentionne le path protégé
#      /home/user/projects/IntegrationSuiteLogs/IntegrationSuiteLogs/
#      (en absolu OU en relatif "IntegrationSuiteLogs/IntegrationSuiteLogs")
#   ET
#   2. utilise un opérateur potentiellement destructif :
#      rm, mv, sed -i, redirection > / >>, tee, truncate, cp (vers ce path),
#      chmod, chown
#
# Pour toute autre commande, le hook reste silencieux (laisse passer le
# bypass défini par defaultMode=bypassPermissions).
#
# Limites connues (compromis assumés pour rester simple) :
#   - Si l'utilisateur fait `cd IntegrationSuiteLogs/IntegrationSuiteLogs && rm foo`,
#     la commande `cd` n'est pas destructive et le `rm foo` (sans le path
#     dans la commande elle-même) ne sera pas attrapé. La protection est
#     orientée "path explicite dans la commande".
#   - Pour une protection plus stricte, utiliser un hook prompt (LLM) qui
#     comprend le contexte cwd.
# ============================================================================

set -euo pipefail

# 1. Lire la commande depuis stdin (JSON envoyé par le harness Claude Code)
cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null || true)
[ -z "$cmd" ] && exit 0

# 2. La commande mentionne-t-elle le path protégé ?
if ! echo "$cmd" | grep -qE 'IntegrationSuiteLogs/IntegrationSuiteLogs(/|[[:space:]]|"|'\''|$)'; then
    exit 0
fi

# 3. La commande contient-elle un opérateur destructif ?
if ! echo "$cmd" | grep -qE '(\brm\b|\bmv\b|\bsed[[:space:]]+-i|>>?[[:space:]]|\btee\b|\btruncate\b|\bcp\b|\bchmod\b|\bchown\b|\bdd\b)'; then
    exit 0
fi

# 4. Match : on demande confirmation à l'utilisateur via permissionDecision="ask"
cat <<'JSON'
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "ask",
    "permissionDecisionReason": "Commande Bash potentiellement destructive sur le code CAP protege (IntegrationSuiteLogs/IntegrationSuiteLogs/). Confirmation requise."
  }
}
JSON
