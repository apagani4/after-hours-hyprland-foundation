# Window switcher capsule and native preview route

Status: Functional in nested review, physical review pending.

The quick_switcher setting keeps its existing identity. The desktop strip
and STUDIO transaction format remain compatible. The switcher model supplies
recent windows, grouping information and page indices. The icon renderer
can be replaced independently. The current view uses one horizontal page,
a single focused title and search on demand. A visible search action and /
reveal the input. The public Noctalia panel manifest sets width numerically
or to fill. Only height supports content measurement. The icon strip adapts
to its contents inside the same 920-wide native surface used by the desktop
strip. There is no thumbnail option in settings.

| Native path in the pinned 5.6.0 checkout | Finding |
| --- | --- |
| src/shell/switcher/window_switcher.cpp and styles | WindowSwitcher accepts noctalia msg window-switcher, with hold, reverse, scope and close/hide. Its carousel, compact, icons and grid styles already exist. |
| window_switcher_shortcut_state.h and WindowSwitcher::onKeyboardModifiers | Native shortcut sessions track Ctrl/Alt/Super and can commit on release. The compositor must deliver the shortcut and modifier state. |
| WindowSwitcher::ensureSurface and onPointerEvent | The native exclusive overlay covers the selected output and has a dim plane, keyboard and pointer navigation. The source does not expose a matching text search field. |
| capture/toplevel_thumbnail_capture.h, enqueueMissingThumbnailCaptures and captureNextThumbnail | The native switcher and patch 0006 use the same capture class but maintain separate queues. 0006 requests 512×320. Native targets are style/output dependent. Icons mode skips capture. Missing handles, minimized entries and failed frames fall back to app identity. These paths make no guarantee about individual XWayland/fullscreen frames or gaming policy. |
| Switcher styles and native theme configuration | They inherit the active palette. Comparing the native compact and icons styles on hardware is a separate review. Wiring the existing native switcher takes configuration. Exposing its frames safely to the Luau renderer and making both presentations share search/selection would be a medium native change. |

Keep the current Super + Tab bridge during physical review of the desktop
strip. Portable Alt + Tab and Alt + Shift + Tab continue their compositor
cycle. Separate the window and workspace bindings after the desktop strip
has been reviewed, with one active selector for the window chord. The
session bridge removes only owned handles and declines external duplicates.

The follow-up gives the quick switcher its own 744 px manifest entry.
The managed shortcut reads STUDIO's effective preference at invocation;
the existing spatial_overview ID remains a compatibility entry for
external callers. The content fits the current page or search result
inside the native frame. The frame itself stays fixed because the
Noctalia v5.6.0 manifest has no content width.

## 2026-12-26 session opt-in review

The portable baseline now registers reversible Lua handles for
`Alt+Tab`/`Alt+Shift+Tab`. An explicit `--native-window-switcher` session option
temporarily replaces only those two owned handles with Noctalia v5.6.0's native
selector, and restore reinstates the baseline cycle. If a binding is external
or ambiguous, the integration leaves it unchanged and skips the opt-in. The
fresh profile seed uses the native `compact` style; default sessions keep the
portable compositor cycle.

Nested tests at 1366×768 and 1920×1080 confirmed forward/reverse selection,
modifier-held release, config-reload reapplication, and baseline restoration.
They also reproduced one boundary: on a very fast `Alt+Tab` tap, the modifier
release can arrive before Noctalia has keyboard focus, leaving the overlay
open until Escape. The opt-in therefore remains `Experimental`; it is not the
default until a physical keyboard review and a reliable short tap are
confirmed. No C++ code or staged runtime was changed for this session path.
