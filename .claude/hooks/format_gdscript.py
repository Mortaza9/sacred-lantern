"""Claude Code PostToolUse hook: formats a GDScript file right after Claude edits it.

Reads the hook event (JSON) from stdin. If the edited file is a .gd file and
gdformat (from gdtoolkit) is installed, runs gdformat on it.

If gdformat cannot parse the file, the edit left a syntax error: the hook prints
gdformat's message to stderr and exits 2, so Claude sees it right away (the edit
itself has already happened). In every other case it exits 0 and stays silent.
"""

import json
import shutil
import subprocess
import sys


def main() -> int:
    try:
        event = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return 0
    path = (event.get("tool_input") or {}).get("file_path", "")
    if not path.endswith(".gd") or "/addons/" in path.replace("\\", "/"):
        return 0
    gdformat = shutil.which("gdformat")
    if gdformat is None:
        return 0
    result = subprocess.run([gdformat, path], capture_output=True, text=True, check=False)
    if result.returncode == 0:
        return 0
    message = (result.stderr or result.stdout).strip()
    print(f"gdformat could not parse {path}; fix this syntax error:\n{message}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
