# Visual cohesion design study

The composition uses a horizontal blue-green rail with a warm navigation group
above an opaque dock. The rail reads as one surface with three functional areas, not separate
islands. Workspaces and launcher lead. A small clock opens the calendar from the center. Media appears alongside the system controls when
there is an active player. Use the same typography and selection colors in the
launcher, contextual controls and STUDIO.

In the empty state, one compact, asymmetric calendar sits above the lower left
of the artwork. The illuminated architecture on the right balances its weight.
No second clock. The calendar remains optional. At work, opaque application
surfaces, closely related neutrals and a restrained focus border carry the
composition even if the image is covered. Fullscreen gives the output to the
application. Other outputs continue to behave independently.

The dark dock is the second point of gravity. Use application icons at their
native colors. The grouped-window picker should read as a small index of
documents, with an application heading, separate rows for title and workspace,
and a consistent right-hand edge for window actions. Favor real metadata over
placeholder imagery. Keep the application actions below the index.

On multiple displays, continue the rail and use the same material for the
dock. Assign the environmental detail to a single display by default. Allow
other backgrounds, different layouts and per-output preferences through the
native configuration. Animation should guide the transition to a picker and
then rest. Reserve decorative motion for optional exploration.

This is a design study. Screen captures of the actual implementation are kept
separately under the persisted evidence directory.

## Runtime decisions

Patch 0004 reconciles the widget host on compositor events. It uses active
workspace occupancy in everyday and confirmed fullscreen state on the same
display in every mode. A nested test exposed a case where wlr toplevel
output state alone was insufficient, so Hyprland's existing workspace service
reads the hasfullscreen flag and refreshes on its fullscreen event.
Nothing polls for desktop occupancy. The editor uses separate surfaces.

Patch 0005 retains the XDG dock popup but gives windows a two-line index with
a stable marker and monitor-aware metadata, using an exact ID or the existing
unambiguous fallback. Applications still use native icons. The switcher's
one-shot thumbnail capture is a different surface and has its own queue and
cancellation. A dock integration would require exact ext handles, cancellation
when a popup closes, and explicit bounds and texture ownership. The dock has
no thumbnail capture path in this revision.
