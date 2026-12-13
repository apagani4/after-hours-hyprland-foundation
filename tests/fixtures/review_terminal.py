"""A local terminal workload. Never dispatch or echo incoming escape sequences."""
import os
from pathlib import Path
import shutil
import sys
import termios
import tty

files = sorted(Path("/work/Archive").rglob("*"))
columns = max(28, min(76, shutil.get_terminal_size().columns - 3))
print("\033[1;36m  /work/Archive\033[0m")
print("\n  \033[1m$ \033[0mfind . -type f -print")
for item in files:
    if item.is_file():
        name = str(item.relative_to("/work/Archive"))
        print(f"  \033[33m{item.stat().st_size/1024:6.1f} KiB\033[0m  {name[:columns - 13]}")
print("\n  \033[1m$ \033[0mhead -8 Edition.md\n")
for row in Path("/work/Archive/Edition.md").read_text().splitlines()[:8]:
    print("  " + row[:columns])
print("\n  \033[1;32m✓\033[0m Ready for review\n")
sys.stdout.flush()
fd = sys.stdin.fileno()
attrs = termios.tcgetattr(fd)
try:
    tty.setraw(fd)
    while True:
        data = os.read(fd, 100)
        if not data:
            break
        # Count, never record user-supplied keystrokes or their content.
        with Path("/work/terminal-input.count").open("a") as out:
            out.write(str(len(data)) + "\n")
        if data in (b"\x03", b"\x04"):
            break
finally:
    termios.tcsetattr(fd, termios.TCSANOW, attrs)
