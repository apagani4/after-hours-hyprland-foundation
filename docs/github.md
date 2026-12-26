# Publication handoff

This document records the checks required before any owner-authorized GitHub
publication. It does not create a repository, change a remote, select a public
license, or publish commits.

Before publication, inspect the configured remote and its destination directly
in the target checkout. Do not infer the destination from the remote name, and
do not assume that `main` contains the current Noctalia foundation: the local
`main` history still contains the legacy Quickshell/Atlas shell. The owner must
choose a publication base or authorize a migration separately.

Publication remains blocked until the root license and third-party notices,
asset provenance and distribution rights, source hygiene, reproducible clean
installation, and supported-platform claims have been reviewed. An
`informe.txt`, local preview evidence, build state, or private beta release
must not be added as a substitute for that review.
