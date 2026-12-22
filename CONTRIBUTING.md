# Contributing to Literal Click Bait

## Engineering Standards
- **Indentation:** Strict **TAB** indentation across all `.gd`, `.json`, and `.gdshader` files (enforced via `.editorconfig`).
- **Typing:** Use explicit static typing on all GDScript variables, parameters, and return types.
- **Comments:** Keep file headers and inline comments clear and beginner-readable so anyone auditing the source can understand how it works.
- **Strict Decoupling:** Files inside `core/` must never import or reference nodes from `ui/` or `scenes/`.
- **Design-Out-the-Toggle Inclusivity:** Never rely on color alone for state, never lock essential actions behind mandatory holds, and avoid adding separate "accessibility mode" switches when the core interaction can be made universally usable instead.
- **Zero-Permission Rule:** Pull requests introducing `INTERNET`, `RECORD_AUDIO`, background telemetry, or external network calls will be rejected.

## Branch Structure (Promotion Rules TBD)
| Branch | Role |
| :--- | :--- |
| `main` | Primary baseline branch |
| `release` | Tagged production builds for Google Play & public releases |
| `stage` | Pre-release integration and closed-beta candidates |
| `test` | Device QA and automated headless test verification |
| `fuckitweball` | Experimental sandbox, rapid UI prototyping, and AI agent work |

*Exact branch protection, PR gates, and promotion rules between these five branches will be defined later.*
