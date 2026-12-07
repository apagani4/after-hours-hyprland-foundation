# Private GitHub handoff

The local GitHub CLI is installed and authenticated, but this repository has
no remote and no remote repository currently exists. No remote, repository or
push was created in Phase 02.

After the owner explicitly authorizes publication, run from the repository
root:

```bash
gh repo create after-hours-hyprland --private --source=. --remote=origin
git push -u origin main
```

The second command is intentionally not part of any script and must remain a
manual, authorized action. Before running it, repeat the repository hygiene
scan, confirm that `informe.txt` is ignored and inspect `git diff --cached`.
