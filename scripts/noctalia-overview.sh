#!/bin/sh
# Read the effective STUDIO preference on each invocation, including legacy names.
runtime=${1:-noctalia}
layout=$("$runtime" msg config-get 'plugin_settings."after-hours/ambient-instrument".overview_layout' 2>/dev/null) || layout=
# IPC serializes TOML strings with single or double quotes.
case "$layout" in
    \'*\'|\"*\") layout=${layout#?}; layout=${layout%?} ;;
esac
case "$layout" in
    desktop_strip|lanes|focus_strip|storyboard) panel=spatial_overview ;;
    *) panel=quick_switcher ;;
esac
exec "$runtime" msg panel-toggle "after-hours/ambient-instrument:$panel"
