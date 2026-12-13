# Reviewing the desktop without using the personal session

Run from the experimental checkout under a Wayland parent. There is no
headless seat assumption. Hyprland uses the absolute parent socket for its
Aquamarine transport, while all child listeners live in a short, owner-only
runtime. This supersedes the shared runtime discovery in ADRs 0045 and 0046.
Hyprland 0.57.2 with Aquamarine 0.16.0 created the command socket **before**
the first query. A lock contains both the child PID and its Wayland display.
The runner also checks kernel peer credentials on the display and both IPC
sockets. Sorting signatures or linking sockets is unsafe.

```fish
./scripts/nested-review.sh -- hyprctl -j monitors
./scripts/nested-review.sh -- python3 -c 'import sys; sys.path.insert(0,"tests/fixtures"); import review; print(review.outputs((1366,768,1,0,0,0),(1440,2560,1.25,1,-2048,0)))'
```

The runner stops the command and compositor groups on exit. Interrupt with
Ctrl-C. The compositor and command leader also have a Linux parent-death
signal. `python3 tests/fixtures/nested_lifetime_review.py` verifies abrupt
supervisor exit without sending input or modifying the parent compositor.
The private D-Bus ends with the runner and does not search the host's
service activation directories. Its system bus address points nowhere.
The printed scratch path contains logs for local diagnosis only. Keep the
persistent evidence separately, after inspection. Use isolated profiles for
apps that also consult non-XDG paths. Never import a host session bus or
Wayland environment into a child command.

The optional input fixture requires the system Wayland development tools
and two locally reviewed XML protocols. Stage the [wlr virtual pointer
definition](https://github.com/swaywm/wlr-protocols/blob/b010a03648b88d143236de193bddbfea0c08bc84/unstable/wlr-virtual-pointer-unstable-v1.xml)
under `deps/review/` in the external Noctalia development tree. The keyboard
protocol is already in the pinned upstream tree. Keep the original licenses
with the files. `./scripts/build-review-input.sh` checks both hashes before
building outside the checkout. It installs nothing.

Import `tests/fixtures/review.py` from a nested review. Set virtual outputs
before opening clients. The arguments are physical width, physical height,
scale, transform and logical origin. Coordinates for pointer motion are
output-local logical pixels. Inspect the new state after motion. A click
requires a fresh target and checks focus, clients, cursor, geometry, layers
and pixels on the child display again. A mismatch invalidates the action.
For a window operation also supply the current synthetic client. Re-evaluate
the complete target if the display changes. Never reuse a previous click.
Captures use the output's native scale. Input here is virtual, never physical.

See [Hyprland IPC](https://wiki.hypr.land/IPC/), the pinned
[lock implementation](https://github.com/hyprwm/Hyprland/blob/v0.57.2/src/Compositor.cpp)
and the [Wayland backend](https://github.com/hyprwm/aquamarine/blob/v0.16.0/src/backend/Wayland.cpp).
