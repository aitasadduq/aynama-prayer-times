# aynama-prayer-times

Open-source Muslim Prayer & Spiritual Companion app. Android + iOS + watchOS + WearOS. Architecture approach is "fully independent native projects + shared JSON test vectors" (see `architecture-design.md`).

## Design system

**Read `DESIGN.md` before any UI work.** It governs color, typography, composition, watch scale, and the Two Deliberate Departures (typographic Qibla, prayer timeline ribbon). If a proposed surface contradicts DESIGN.md, update DESIGN.md first, then the code.

Hard rules (non-negotiable):
- No circular progress rings. Anywhere.
- No mosque-green, emerald, teal, purple, or indigo in the palette.
- No Arabic calligraphy used decoratively.
- No system-default sans (Inter, Roboto, Arial) as final choice — use Fraunces + IBM Plex.
- Watch scale uses only 3 tokens: ink, parchment, saffron.

## Starting and verifying UI work

Earlier PRs already fixed alignment, spacing, seamless backgrounds and Liquid Glass. A branch cut
from a stale base silently loses those fixes.

- Before creating a branch: `git fetch origin`, then branch from `origin/<base>` (never the local
  `main`). Confirm `git rev-list --count HEAD..origin/<base>` is `0`.
- After a rebase or merge, run `xcodegen generate` in `ios/` (the Xcode project is gitignored).
- Verify iOS changes on an iOS 26 simulator (Liquid Glass) with `AYNAMA_SCREENSHOT_FIXTURES=1`,
  and on Android in light and dark. The iOS 18 simulator has no glass and hides regressions.
- For each screen you touch, also open the adjacent screens (Home, Settings, Notifications, Qibla)
  and compare margins (24pt), row spacing and the edge-to-edge background against the screens
  that were not changed.

## Required CI validation

Every change must be tested through **both Android and iOS CI**, including platform-specific
and documentation changes. `.github/workflows/ios.yml` runs the full mobile workflow on every
push and pull request, with no path filters or label-based opt-outs.

Before declaring work complete, push the final revision and confirm the **Android and iOS**
check passes for that revision. It requires vector validation, Swift domain tests, iOS simulator
persistence and UI tests, Android builds/lint/unit tests, phone instrumentation, and Wear OS
instrumentation. Add meaningful regression tests for changed behavior in the same PR. Fix
failed checks and rerun them; local compilation or typechecking alone is insufficient. If CI
cannot run, report the blocker and leave validation explicitly incomplete.

## Skill routing

When the user's request matches an available skill, ALWAYS invoke it using the Skill
tool as your FIRST action. Do NOT answer directly, do NOT use other tools first.
The skill has specialized workflows that produce better results than ad-hoc answers.

Key routing rules:
- Product ideas, "is this worth building", brainstorming → invoke office-hours
- Bugs, errors, "why is this broken", 500 errors → invoke investigate
- Ship, deploy, push, create PR → invoke ship
- QA, test the site, find bugs → invoke qa
- Code review, check my diff → invoke review
- Update docs after shipping → invoke document-release
- Weekly retro → invoke retro
- Design system, brand → invoke design-consultation
- Visual audit, design polish → invoke design-review
- Architecture review → invoke plan-eng-review
- Save progress, checkpoint, resume → invoke checkpoint
- Code quality, health check → invoke health
