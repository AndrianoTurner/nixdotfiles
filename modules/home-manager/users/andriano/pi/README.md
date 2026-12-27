# Pi configuration

`default.nix` deploys the shared lead instructions, style-only `APPEND_SYSTEM.md`,
generated role definitions, and the role routing policy. Edit `_routing.nix` for
role models, tools, identities, and prompt content; edit the body fragments in
`agents/`, not deployed files in `~/.pi`. The routing JSON includes each role's
identity, full prompt, tool list, model, and reasoning level for the Plannotator
handoff extension.

## Roles and routes

| Role | Model | Purpose |
| --- | --- | --- |
| `scout` | `opencode-go/deepseek-v4.1-flash` | Bounded read-only reconnaissance |
| `worker` | `opencode-go/deepseek-v4.1-flash` | Routine scoped implementation |
| `specialist` | `openai-codex/gpt-6-luna` | Difficult or correctness-sensitive implementation |
| `architect` | `openai-codex/gpt-6.3-astra` | Read-only design analysis |
| `reviewer` | `openai-codex/gpt-6.3-astra` | Independent review |
| `verifier` | `openai-codex/gpt-6-luna` | Independent acceptance assessment |
| `checker` | `opencode-go/deepseek-v4.1-flash` | Prescribed checks |

Implementation recommendations are limited to DeepSeek Flash through OpenCode
Go and Luna through OpenAI Codex. Do not select Luna through OpenCode Go or
silently substitute a provider or model. The Plannotator handoff extension
validates the selected writer role, model availability, and routing policy
before starting a plan.

Child roles inherit project context and skills, but not the lead's global
instructions. Each receives the shared child-agent rules and its role-specific
prompt in a fresh context. Read-only roles have no Bash tool; checker can run
prescribed commands, and worker and specialist can edit within their assigned
scope. Nested delegation is disabled, with at most eight asynchronous runs per
session.

## Plannotator

Plannotator remains configured in external execution mode. Approved plans are
queued and deduplicated by the handoff extension and sent into the current
session without creating a new session or switching models. The user chooses a
configured writer route default or an approved model and thinking level for the
plan; cancelled or failed approvals do not start it. Use `/plannotator-review`
for final browser review before committing. Herdr remains available as the
session launcher; the separate Hunk application is unaffected.
