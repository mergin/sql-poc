---
applyTo: "plsql/**/*.pk*"
description: "Use when editing Oracle PL/SQL package specs and bodies in this repository."
---

# PL/SQL File Instructions

## Scope
Applies to package files in plsql.

## Package Contract Rules
- Do not change public procedure or function signatures unless explicitly requested.
- Keep package spec and body synchronized.
- Keep parameter naming stable and descriptive.
- Preserve default parameter values unless a requirement changes.

## Query and Logic Rules
- Keep SQL deterministic for identical input and rule version.
- Prefer explicit joins and predicates over implicit behavior.
- Avoid dynamic SQL unless required.
- Keep score logic bounded and predictable.
- Keep reason code output parseable and stable.

## Error and Transaction Rules
- Use clear exception handling with minimal side effects.
- Do not swallow errors silently unless explicitly intentional and documented.
- Keep COMMIT usage aligned with existing run-level transaction behavior.
- Avoid introducing autonomous transactions unless required by design.

## Performance Rules
- Minimize repeated queries in loops when practical.
- Prefer set-based operations where reasonable.
- Add indexes via schema scripts if new access patterns require them.

## Documentation and Testing
- Update docs/techspec.md when package behavior changes.
- Update docs/funcspec.md if behavior contract changes.
- Update tests/test_integrity_specs.sql or behavior_specs seeds when rule behavior changes.
