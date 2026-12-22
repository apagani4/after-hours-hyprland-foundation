"""Disposable, offline real applications. No host home, profiles or desktop bus."""
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import sys

from review import check, inspect
from nested_session import verify
from xwayland_identity import verified_nested_xwayland

ENTRIES = {
    "firefox": ("firefox", "Firefox", "firefox"),
    "dolphin": ("org.kde.dolphin", "Dolphin", "org.kde.dolphin"),
    "kitty": ("kitty", "kitty", "kitty"),
    "alacritty": ("Alacritty", "Alacritty", "Alacritty"),
    "kate": ("org.kde.kate", "Kate", "kate"),
    "zenity": ("review-gtk", "Reader", "text-x-generic"),
    "gtk3": ("org.afterhours.review.gtk3", "GTK 3 Probe", "applications-graphics"),
    "gtkminimize": ("org.afterhours.review.minimize", "Minimize Request Probe", "window-minimize"),
    "gtkx11": ("org.afterhours.review.xwayland", "Synthetic XWayland", "applications-graphics"),
    "haruna": ("org.kde.haruna", "Haruna", "haruna"),
}


def prepare():
    root = verify()
    inspect()
    check(Path("/usr/bin/bwrap").is_file(), "Bubblewrap required for review apps")
    repo = Path(os.environ["AH_REVIEW_REPO"])
    bindir = root / "bin"
    desktop = root / "data/applications"
    work = root / "work"
    archive = work / "Archive"
    for folder in (bindir, desktop, archive, root / "home", root / "app-profiles",
                   archive / "Proofs", archive / "References", archive / "Photographs", archive / "Interviews"):
        folder.mkdir(parents=True, exist_ok=True)
    (root / "passwd").write_text(f"review:x:{os.getuid()}:{os.getgid()}:Review:/work:/bin/sh\n")
    (root / "group").write_text(f"review:x:{os.getgid()}:\n")
    for exe, (app, label, icon) in ENTRIES.items():
        if exe == "haruna" and not Path("/usr/bin", exe).is_file():
            continue
        binary = "python3" if exe in ("gtk3", "gtkminimize", "gtkx11") else exe
        check(Path("/usr/bin", binary).is_file(), f"Missing review application {exe}")
        wrapper = bindir / exe
        wrapper.write_text('#!/bin/sh\nexec /usr/bin/python3 "$AH_REVIEW_REPO/tests/fixtures/review_apps.py" ' +
                           exe + ' "$@"\n')
        wrapper.chmod(0o700)
        (desktop / (app + ".desktop")).write_text(
            f"[Desktop Entry]\nType=Application\nName={label}\nIcon={icon}\nExec={wrapper}\n"
            f"StartupWMClass={exe}\nTerminal=false\n")
    (root / "config/mimeapps.list").write_text(
        "[Default Applications]\nx-scheme-handler/https=firefox.desktop\ntext/html=firefox.desktop\n"
        "inode/directory=org.kde.dolphin.desktop\n")
    art = repo / "assets/backgrounds/noctalia-creative"
    shutil.copyfile(art / "viaduct.jpg", archive / "Proofs/Viaduct.jpg")
    shutil.copyfile(art / "observatory-single.jpg", archive / "Photographs/Night.jpg")
    shutil.copyfile(repo / "tests/fixtures/review_terminal.py", work / "terminal.py")
    shutil.copyfile(repo / "tests/fixtures/gtk3_theme_probe.py", work / "gtk3_theme_probe.py")
    shutil.copyfile(repo / "tests/fixtures/minimize_request_demo.py", work / "minimize_request_demo.py")
    shutil.copyfile(repo / "tests/fixtures/xwayland_demo.py", work / "xwayland_demo.py")
    shutil.copyfile(repo / "integrations/noctalia/apps/paper-kitty.conf", work / "paper-kitty.conf")
    shutil.copyfile(repo / "integrations/noctalia/apps/dusk-kitty.conf", work / "dusk-kitty.conf")
    page = (repo / "tests/fixtures/review-editorial.html").read_text()
    (archive / "Crossing.html").write_text(page.replace("../../assets/backgrounds/noctalia-creative/viaduct.jpg",
                                                         "Proofs/Viaduct.jpg"))
    (archive / "Edition.md").write_text(
        "# Crossing at dusk\n\nNotes for the autumn edition\n\n"
        "- [x] Photograph the northern span\n- [x] Compare prints under daylight\n"
        "- [ ] Check the second proof\n- [ ] Prepare the final captions\n\n"
        "## Working sequence\n\n01  A coastal railway\n02  The long evening\n03  Windows facing west\n"
        "04  A last train above the water\n\n"
        "## Paper\n\nUse warm stock for the illustrations and matte white for the photographs.\n")
    (archive / "Schedule.csv").write_text("Time,Stop\n17:10,Harbour\n17:38,North bridge\n18:05,Studio\n")
    (archive / "Interviews/Questions.md").write_text("# Field notes\n\nHow does the light change before sunset?\n")
    os.environ["PATH"] = str(bindir) + os.pathsep + os.environ["PATH"]


def run(exe, *options):
    check(exe in ENTRIES, "Unexpected test client")
    if exe == "kitty":
        marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-kitty-launch-requested"
        names = ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME",
                 "XDG_DATA_DIRS", "AFTER_HOURS_APP_XDG_CONFIG_HOME")
        marker.write_text("\n".join(f"{name}={os.environ.get(name, '<unset>')}" for name in names) + "\n")
    title = None
    flags = []
    if options and options[0] in ("--option", "--override"):
        check(exe in ("kitty", "alacritty") and len(options) % 2 == 0, "Invalid terminal launch")
        for flag, value in zip(options[::2], options[1::2]):
            check(flag == ("--override" if exe == "kitty" else "--option")
                  and re.fullmatch(r'[\w.]+=(?:#[0-9a-fA-F]{6}|"#[0-9a-fA-F]{6}")', value), "Invalid terminal color")
        flags = list(options)
    elif len(options) == 3 and options[1] == "--config" and options[2] in (
            "/work/paper-kitty.conf", "/work/dusk-kitty.conf"):
        check(exe == "kitty", "Isolated Kitty references are only for Kitty")
        title, flags = options[0], list(options[1:])
    elif exe == "kitty" and len(options) == 2 and options[1] == "--unknown-review-class":
        title = options[0]
        flags = ["--class", "after-hours-synthetic-unknown-game"]
    elif options:
        check(len(options) == 1 and exe in ("kitty", "alacritty", "gtkx11"), "Unexpected review options")
        title = options[0]
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    # The alpha may intentionally pass profile-specific XDG roots.
    for role in ("config", "cache", "data", "state"):
        key = f"XDG_{role.upper()}_HOME"
        check(Path(os.environ[key]).resolve().is_relative_to(root), "Host application profile rejected")
        os.environ[key] = str(root / role)
    verify()
    inspect()
    bus = os.environ["DBUS_SESSION_BUS_ADDRESS"].split(",", 1)[0].removeprefix("unix:path=")
    check(Path(bus).is_socket() and Path(bus).name.startswith("dbus-"), "Private bus missing")
    args = ["/usr/bin/bwrap", "--unshare-net", "--unshare-pid", "--unshare-uts",
            "--hostname", "review", "--die-with-parent", "--proc", "/proc", "--dev", "/dev",
            "--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin",
            "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib", "/lib64",
            "--ro-bind", "/etc/fonts", "/etc/fonts", "--ro-bind", "/etc/ld.so.cache", "/etc/ld.so.cache",
            "--ro-bind", root / "passwd", "/etc/passwd", "--ro-bind", root / "group", "/etc/group",
            "--ro-bind-try", "/etc/localtime", "/etc/localtime",
            "--ro-bind-try", "/var/cache/fontconfig", "/var/cache/fontconfig",
            "--bind", root, root, "--bind", bus, bus, "--bind", root / "home", os.environ["HOME"],
            "--bind", root / "work", "/work", "--chdir", "/work",
            "--setenv", "PATH", "/usr/bin", "--setenv", "XDG_DATA_DIRS", "/usr/share",
            "--setenv", "MOZ_CRASHREPORTER_DISABLE", "1", "--setenv", "NO_AT_BRIDGE", "1",
            "--setenv", "LIBGL_ALWAYS_SOFTWARE", "1", "--setenv", "QT_QUICK_BACKEND", "software"]
    profile = root / "app-profiles" / exe
    profile.mkdir(exist_ok=True)
    if exe == "firefox":
        (profile / "user.js").write_text(
            'user_pref("browser.startup.homepage_override.mstone", "ignore");\n'
            'user_pref("browser.aboutwelcome.enabled", false);\n'
            'user_pref("datareporting.policy.firstRunURL", "");\n'
            'user_pref("browser.shell.checkDefaultBrowser", false);\n')
        args += ["--", "/usr/lib/firefox/firefox", "--no-remote", "--new-instance",
                 "--profile", profile, "file:///work/Archive/Crossing.html"]
    elif exe == "kate":
        args += ["--", "/usr/bin/kate", "-n", "-s", "Review", "/work/Archive/Edition.md"]
    elif exe == "dolphin":
        args += ["--", "/usr/bin/dolphin", "--new-window", "/work/Archive"]
    elif exe == "zenity":
        args += ["--", "/usr/bin/zenity", "--text-info", "--title=Reading notes",
                 "--filename=/work/Archive/Edition.md", "--width=560", "--height=420"]
    elif exe == "gtk3":
        args += ["--", "/usr/bin/python3", "/work/gtk3_theme_probe.py"]
    elif exe == "gtkminimize":
        args += ["--", "/usr/bin/python3", "/work/minimize_request_demo.py"]
    elif exe == "gtkx11":
        display, x_socket, auth, _ = verified_nested_xwayland()
        args += ["--dir", "/tmp/.X11-unix", "--bind", x_socket, x_socket,
                 "--setenv", "DISPLAY", display, "--setenv", "GDK_BACKEND", "x11"]
        if auth:
            args += ["--setenv", "XAUTHORITY", auth]
        args += ["--", "/usr/bin/python3", "/work/xwayland_demo.py",
                 title or "After Hours synthetic XWayland"]
    elif exe == "haruna":
        args += ["--", "/usr/bin/haruna", "file:///work/Archive/Review.mp4"]
    else:
        label = title or ("Print proofs" if exe == "kitty" else "Archive")
        args += ["--", "/usr/bin/" + exe, "--title", label, *flags]
        if exe == "alacritty":
            args += ["-e"]
        else:
            args += ["--override", "confirm_os_window_close=0"]
        args += ["python3", "/work/terminal.py"]
    os.execv(args[0], args)


def launch(exe, title=None, *options):
    root = verify()
    inspect()
    with (root / (exe + ".log")).open("ab") as out:
        return sp.Popen([sys.executable, __file__, exe] + ([title] if title else []) + list(options),
                        stdout=out, stderr=sp.STDOUT)


if __name__ == "__main__":
    run(*sys.argv[1:])
