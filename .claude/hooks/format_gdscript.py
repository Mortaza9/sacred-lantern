"""Claude Code PostToolUse hook: formats a GDScript file right after Claude edits it.

Reads the hook event (JSON) from stdin. If the edited file is a .gd file and
gdformat (from gdtoolkit) is installed, runs gdformat on it. Otherwise does nothing.
Never blocks Claude: always exits 0.
"""

import json
import shutil
import subprocess
import sys


def main() -> None:
    try:
        event = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return
    path = (event.get("tool_input") or {}).get("file_path", "")
    if not path.endswith(".gd") or "/addons/" in path.replace("\\", "/"):
        return
    gdformat = shutil.which("gdformat")
    if gdformat is None:
        return
    subprocess.run([gdformat, path], capture_output=True, check=False)


if __name__ == "__main__":
    main()
    sys.exit(0)
