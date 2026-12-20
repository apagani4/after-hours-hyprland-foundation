"""Validate the compositor preference boundary without a live compositor."""
import importlib.util
from pathlib import Path


REPO = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "after_hours_compositor_preferences", REPO / "scripts/compositor-preferences.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

expected = {
    "scroll_factor": ("input:scroll_factor", "float"),
    "keyboard_layout": ("input:kb_layout", "string"),
    "keyboard_variant": ("input:kb_variant", "string"),
    "keyboard_options": ("input:kb_options", "string"),
    "numlock_by_default": ("input:numlock_by_default", "bool"),
    "focus_under_fullscreen": ("misc:on_focus_under_fullscreen", "int"),
}
for key, (option, kind) in expected.items():
    assert module.OPTIONS[key][0] == option and module.OPTIONS[key][1] == kind

assert module.config_value("scroll_factor", 2.5) == 2.5
assert module.config_value("keyboard_layout", "es,us") == "es,us"
assert module.config_value("keyboard_variant", ",intl") == ",intl"
assert module.config_value("keyboard_options", "caps:escape,grp:alt_shift_toggle") == "caps:escape,grp:alt_shift_toggle"
assert module.config_value("numlock_by_default", True) is True
assert module.config_value("focus_under_fullscreen", 2) == 2
assert 'kb_options = "caps:escape"' in module.nested_lua({"keyboard_options": "caps:escape"})

for key, invalid in (("keyboard_layout", "us; os.execute('bad')"),
                     ("keyboard_variant", "nodeadkeys\nnext"),
                     ("keyboard_options", "caps:escape;true"),
                     ("scroll_factor", 101),
                     ("focus_under_fullscreen", 3)):
    try:
        module.config_value(key, invalid)
    except module.PreferenceError:
        pass
    else:
        raise AssertionError(f"Invalid {key} value was accepted: {invalid!r}")

assert module.requires_preview({"keyboard_layout": "es"})
assert module.requires_preview({"focus_under_fullscreen": 0})
assert module.requires_preview({"mouse_sensitivity": 0.8})
assert module.requires_preview({"scroll_factor": 4.0})
assert not module.requires_preview({"mouse_sensitivity": 0.5, "scroll_factor": 2.0})

bindings, conflicts = module.binding_inventory([
    {"modmask": 64, "key": "TAB", "dispatcher": "HL.Dispatcher(exec_cmd)", "mouse": False},
    {"modmask": 64, "key": "TAB", "dispatcher": "HL.Dispatcher(cycle_next)", "mouse": False},
    {"modmask": 64, "key": "272", "dispatcher": "HL.Dispatcher(drag)", "mouse": True},
])
assert bindings[0]["chord"] == "SUPER+TAB" or bindings[1]["chord"] == "SUPER+TAB"
assert len(conflicts) == 1 and conflicts[0]["chord"] == "SUPER+TAB"
assert any(item["chord"] == "SUPER+mouse:272" for item in bindings)

print("PASS typed scroll, XKB, numlock, fullscreen-focus, confirmation routing and read-only bind conflict checks")
