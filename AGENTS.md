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

## Git hygiene

Never commit generated logs, screenshots, runtime sockets, secrets, or local
host snapshots. Local commits are allowed; remote publication is not.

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
