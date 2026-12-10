"""Insert LLM_TEMPERATURE into the ai-platform service's environment block (idempotent)."""
from __future__ import annotations

import pathlib

PATH = pathlib.Path("docker-compose.yml")
LINE = "      LLM_TEMPERATURE: ${LLM_TEMPERATURE:-0.1}\n"


def main() -> int:
    lines = PATH.read_text(encoding="utf-8").splitlines(keepends=True)
    if any("LLM_TEMPERATURE" in line for line in lines):
        print("already present")
        return 0
    start = next((i for i, line in enumerate(lines) if line.startswith("  ai-platform:")), -1)
    if start < 0:
        print("ai-platform service not found")
        return 1
    env = next((i for i in range(start, len(lines)) if lines[i].startswith("    environment:")), -1)
    if env < 0:
        print("environment block not found")
        return 1
    lines.insert(env + 1, LINE)
    PATH.write_text("".join(lines), encoding="utf-8")
    print(f"inserted after line {env + 1}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
