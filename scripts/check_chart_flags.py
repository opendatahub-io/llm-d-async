#!/usr/bin/env python3
import re
import sys

try:
    import yaml
except ImportError:
    print("PyYAML is required to validate the rendered chart", file=sys.stderr)
    sys.exit(1)


def fail(message):
    print(f"FAIL: {message}", file=sys.stderr)
    sys.exit(1)


def main():
    if len(sys.argv) != 3:
        fail("usage: check_chart_flags.py RENDERED_YAML HELP_OUTPUT")

    rendered_path, help_path = sys.argv[1], sys.argv[2]
    with open(rendered_path, encoding="utf-8") as handle:
        documents = [doc for doc in yaml.safe_load_all(handle) if doc is not None]

    deployments = [doc for doc in documents if doc.get("kind") == "Deployment"]
    if len(deployments) != 1:
        fail(f"expected one Deployment, found {len(deployments)}")

    containers = deployments[0]["spec"]["template"]["spec"]["containers"]
    matches = [c for c in containers if c.get("name") == "llm-d-async"]
    if len(matches) != 1:
        fail(f"expected one llm-d-async container, found {len(matches)}")

    container = matches[0]
    if container.get("command") != ["/llm-d-async"]:
        fail(f"unexpected command: {container.get('command')!r}")
    if not container.get("image"):
        fail("rendered container has no image")

    args = container.get("args") or []
    used_flags = set()
    for arg in args:
        if isinstance(arg, str) and arg.startswith("--"):
            used_flags.add(arg.split("=", 1)[0])

    if not used_flags:
        fail("rendered container has no flags")

    with open(help_path, encoding="utf-8") as handle:
        help_text = handle.read()
    if not help_text.strip():
        fail("entrypoint --help produced no output")

    known_flags = set(re.findall(r"(?<!\w)--[A-Za-z0-9_.-]+", help_text))
    if not known_flags:
        fail("could not parse any flags from --help output")

    missing = sorted(used_flags - known_flags)
    if missing:
        fail("chart passes undefined flag(s): " + ", ".join(missing))

    print(f"PASS: all {len(used_flags)} rendered flags are defined by the image")


if __name__ == "__main__":
    main()
