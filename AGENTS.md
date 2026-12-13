# After Hours Hyprland — agent rules

## Scope

This repository is a distributable Hyprland project by Andrés Pagani. Keep
personal machine state separate from portable configuration.

## Non-negotiable constraints

- Do not modify Secure Boot, EAC requirements, kernels, NVIDIA configuration,
  partitions, SSH, GNOME, KDE, Discord projects, or `apagani.dev`.
- Do not publish, push, or install third-party dotfiles.
- Do not include usernames, absolute home paths, private IPs, credentials,
  histories, serial numbers, or host-specific data in distributable files.
- Do not claim performance improvements without a measurement.
- Use syntax supported by the installed Hyprland version and verify before
  reloading a live session.
- Preserve and verify backups before changing files outside this repository.

## Architecture

- Keep Hyprland configuration modular and hardware-neutral by default.
- Put personal choices in `config/personal/` and hardware adaptations in
  `config/hardware/` or host profiles.
- Keep UI components, services, scripts, palettes, assets, tests, and docs in
  separate directories.
- Prefer systemd/UWSM integration already present on the host over ad-hoc
  background processes, unless a decision record justifies otherwise.

## Product ambition

- After Hours aspires to be a complete, highly personalizable desktop
  experience on Hyprland, not only a bar accompanied by a few panels.
- Use advanced customization projects as references for elaboration,
  integration and ambition, without copying their aesthetics or implementation.
- Seek compositional, functional and interactive richness without saturation.
- Identity must be present in forms, proportions, typography, iconography,
  materials, behaviour and movement.
- Do not treat simplicity as an automatic virtue, and do not confuse visual
  complexity with quality.
- Question previous decisions when they limit the project's potential while
  preserving and using the functional infrastructure that already works.
- Justify important architectural choices by comparing viable alternatives.
- Keep `direccion-artistica.md` as the transversal artistic reference. Apply
  its distinction between confirmed owner preferences, prior agent decisions
  and unapproved creative hypotheses.

## Dirección artística

- Before making consequential visual decisions, read the owner-provided
  `direccion-artistica.md` reference kept outside the distributable repository.
- Apply its essential principles: composition before effects, material with
  intent, contrast and rhythm, meaningful motion, selection, integration and
  honest separation between real functionality and visual studies.
- Distinguish confirmed owner preferences from previous agent decisions and
  unapproved creative hypotheses. Do not treat a prototype or a palette as a
  final identity without explicit owner approval.
- The reference is guidance for judgment, not a closed visual specification;
  preserve its original wording locally and do not replace it with a summary.

## Change workflow

1. Inspect the live system and current files.
2. Record an architectural decision in `docs/decisions/` when the choice is
   consequential.
3. Use a timestamped backup for live configuration changes.
4. Validate syntax, reload through Hyprland IPC, and collect post-change
   evidence.
5. Record limitations and rollback instructions.

## Quality gate

- Classify every material surface or feature as `Experimental`, `Functional`,
  `Polished` or `Accepted`. A working prototype is not automatically a
  polished or accepted product component.
- Follow the complete cycle: real need, targeted research, structural
  comparison, design, implementation, full-resolution visual review, real-use
  testing and refinement.
- Do not mark a component complete merely because its QML loads, an IPC call
  succeeds, a schema entry exists, or one screenshot was produced.
- Before starting another major surface, inspect the current result at normal
  viewing scale and at full resolution, correct obvious visual defects, and
  record what remains experimental or awaiting owner approval.
- Prefer a small number of deeply refined journeys over a large number of
  first implementations. Keep experiments reversible and do not promote an
  unrefined study to a default solely because it already exists.

## Interface review

- Organize controls by task. Use progressive disclosure where it reduces scanning,
  and keep the main action and recovery visible at supported logical sizes.
- Give each surface a clear hierarchy through type, spacing and alignment.
  Add a container, border, accent or transition only where it distinguishes
  content, interaction or state. Let galleries, menus and direct controls differ.
- Label actions with plain verbs and objects. Distinguish pending, applied,
  keyboard focus, pointer hover and errors through more than hue alone.
- Review light and dark contrast, icon sizes, long labels, and narrow and
  fractional output geometry. Verify keyboard and pointer independently.
- Use theme glyphs for actions and DesktopEntry icons for applications. Record
  the provenance of any external assets and retain native icon fallback.

## Git hygiene

Never commit generated logs, screenshots, runtime sockets, secrets, or local
host snapshots. Local commits are allowed; remote publication is not.

## Visual language and everyday use

- Treat the shell as a complete desktop experience: shared criteria should be
  visible in type, spacing, icon roles, materials, focus, motion and wording,
  while galleries, menus, controls and configuration surfaces may keep
  different compositions when their tasks differ.
- Prefer progressive disclosure and plain action labels over permanent labels,
  decorative slogans, repeated capsules or panels nested without a structural
  reason. Make common actions discoverable without requiring prior Hyprland
  knowledge, while keeping keyboard routes available for experienced users.
- Use theme glyphs for shell actions and real DesktopEntry icons for
  applications. Keep native icon and application appearance fallbacks; do not
  invent per-application iconography or make an unverified external family a
  distribution requirement.
- Review applied, pending, focused, hovered, selected, disabled and error
  states independently. Do not communicate a consequential state through hue
  alone, and inspect long labels, light/dark contrast, narrow outputs and
  fractional geometry before calling a surface polished.
- Scope application theming to the experimental session or an explicitly
  owned profile. Do not silently rewrite GTK, Qt, GNOME, KDE, browser or
  personal application configuration to make a capture look coherent.

## Graphical test isolation

- Run interactive tests on a nested compositor or an isolated graphical session
  with its own Wayland socket, test clients and private configuration. Verify
  the target socket and client identities before input, capture or IPC actions.
- Never send global virtual pointer or keyboard events to a session that
  contains personal applications. If graphical isolation is unavailable, use
  in-process input tests and restrict IPC mutations to uniquely identified test
  clients. Never close unrelated clients.
- Recheck geometry and target identity after every layout change. Do not reuse
  coordinates across layouts. Stop immediately on any mismatch in identity,
  session state or expected geometry.
- For Hyprland 0.57 nested reviews, use `scripts/nested-review.sh` (or an
  equivalent harness) with a short disposable `/tmp/ah-review.XXXXXX` state
  root, an absolute parent Wayland socket, direct Hyprland execution and a
  private D-Bus session without host service activation. Only Aquamarine
  receives the absolute parent Wayland socket. Keep XDG_RUNTIME_DIR, XDG
  config/state/data/cache and both IPC sockets in the private tree. Verify
  the compositor lock, signature and socket peer identities before input
  or mutations. Never link to the host sockets or discover a target by
  sorting compositor instances. Separate pointer motion from clicks and
  recheck the target after hover, magnification, focus or layout changes.
- Capture only isolated synthetic or explicitly authorized content. Do not
  manipulate personal browser profiles or attempt automatic window recovery.

## Persistent visual evidence

- Mission evidence must be stored outside `/tmp`, preferably under
  `$XDG_STATE_HOME/after-hours/previews/` or, when that variable is unset,
  `$HOME/.local/state/after-hours/previews/`.
- Organize evidence by intervention and local commit, and keep a `latest`
  reference to the most recent review when the filesystem supports it.
- Do not add screenshots to Git automatically. Use synthetic or authorized
  content, inspect for private data, and preserve earlier evidence unless
  there is a documented reason to remove it.
- Reports must identify the exact commit, runtime and configuration used for
  regenerated evidence; regenerated captures must not be presented as the
  original images from an earlier session.

## Mission reports

- At the end of every mission, write the complete report to `informe.txt` in
  the repository root.
- The report must include changes, justified decisions, alternatives
  considered, tests, results, limitations, rollback instructions, and the
  local commit.
- Overwrite `informe.txt` with the results of the current mission.
- Keep `/informe.txt` in `.gitignore` and verify that it is not tracked by Git.
- The final Codex response must also include the complete current report, in
  addition to the report location.
- Never include credentials or secrets in the report.
