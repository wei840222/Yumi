#!/usr/bin/env python3
"""Add missing shared MCP servers for Claude, Codex, and Antigravity.

The expected commands come from templates/mcp/servers.json. qmd is the loopback
HTTP server in that spec. bifrost is included only when a URL is passed
(features.bifrost). An existing server is left as it is, including its
credential. A credential already stored on one of the three agents is reused
for a missing bifrost server and is never printed.
"""
import json
import os
import subprocess
import sys
import tomllib


def opt(args, flag):
    if flag not in args:
        sys.stderr.write(f"missing {flag}\n")
        sys.exit(2)
    return args[args.index(flag) + 1]


def expand(value, home):
    if isinstance(value, str):
        return value.replace("$HOME", home)
    if isinstance(value, list):
        return [expand(item, home) for item in value]
    if isinstance(value, dict):
        return {key: expand(item, home) for key, item in value.items()}
    return value


def load_json(path):
    if not os.path.exists(path):
        return {}
    with open(path, "rb") as handle:
        data = json.load(handle)
    return data if isinstance(data, dict) else {}


def load_toml(path):
    if not os.path.exists(path):
        return {}
    with open(path, "rb") as handle:
        return tomllib.load(handle)


def find_header(value):
    if isinstance(value, dict):
        if "x-bf-vk" in value and isinstance(value["x-bf-vk"], str):
            return value["x-bf-vk"]
        for item in value.values():
            found = find_header(item)
            if found:
                return found
    elif isinstance(value, list):
        for item in value:
            found = find_header(item)
            if found:
                return found
    return ""


def redact(text):
    out = []
    for line in text.splitlines():
        if "x-bf-vk" in line.lower():
            out.append("«redacted header»")
        else:
            out.append(line)
    return "\n".join(out)


def run(cmd):
    try:
        done = subprocess.run(cmd, cwd="/tmp", text=True, capture_output=True)
    except FileNotFoundError:
        sys.stderr.write(f"{cmd[0]} is not on PATH\n")
        return False
    if done.returncode != 0:
        sys.stderr.write(redact((done.stderr or done.stdout or "command failed").strip()) + "\n")
        return False
    return True


def patch_codex_header(path, header):
    text = open(path, encoding="utf-8").read()
    marker = "[mcp_servers.bifrost]\n"
    if marker not in text:
        sys.stderr.write("codex bifrost section was not created; header was not written\n")
        return False
    start = text.index(marker) + len(marker)
    next_table = text.find("\n[", start)
    section = text[start:] if next_table < 0 else text[start:next_table]
    if "x-bf-vk" in section:
        return True
    escaped = header.replace("\\", "\\\\").replace('"', '\\"')
    key = "x-bf-vk"
    line = "http_headers = { " + json.dumps(key) + " = \"" + escaped + "\" }\n"
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(text[:start] + line + text[start:])
    return True


def main():
    args = sys.argv[1:]
    apply = "--check" not in args
    home = opt(args, "--home")
    spec = json.load(open(opt(args, "--spec"), encoding="utf-8"))
    bifrost_url = opt(args, "--bifrost-url")
    paths = {
        "claude": opt(args, "--claude-json"),
        "codex": opt(args, "--codex-toml"),
        "antigravity": opt(args, "--agy-json"),
    }
    expected = {
        "codegraph": spec["codegraph"],
        "hindsight": {
            "command": spec["hindsight"]["command"],
            "args": spec["hindsight"]["args"],
        },
        "qmd": {"url": spec["qmd"]["url"]},
    }
    if bifrost_url:
        expected["bifrost"] = {"url": bifrost_url}

    live = {
        "claude": load_json(paths["claude"]).get("mcpServers") or {},
        "codex": load_toml(paths["codex"]).get("mcp_servers") or {},
        "antigravity": load_json(paths["antigravity"]).get("mcpServers") or {},
    }
    header = ""
    for platform in ("claude", "codex", "antigravity"):
        header = header or find_header(live[platform])

    failed = False
    for platform in ("claude", "codex", "antigravity"):
        harness = spec["harness"][platform]
        for name, entry in expected.items():
            current = live[platform].get(name)
            if current is None:
                status = "missing"
            elif matches(name, entry, current, harness, bifrost_url, home):
                status = "keep"
            else:
                status = "keep-differs"
            if status == "missing" and apply:
                status = "add" if add(platform, name, entry, harness, bifrost_url, header, home, paths["codex"]) else "fail"
                if status == "fail":
                    failed = True
            print(f"{platform} {name}: {status}")
    return 1 if failed else 0


def matches(name, entry, current, harness, bifrost_url, home):
    if entry.get("url"):
        return (current.get("url") or current.get("serverUrl")) == entry["url"]
    if current.get("command") != entry["command"]:
        return False
    if list(current.get("args") or []) != expand(entry["args"], home):
        return False
    if name == "hindsight":
        env = current.get("env") or {}
        return env.get("HINDSIGHT_MCP_HARNESS") == harness
    return True


def add(platform, name, entry, harness, bifrost_url, header, home, codex_toml):
    if entry.get("url"):
        if platform == "claude":
            cmd = ["claude", "mcp", "add", "-s", "user", "--transport", "http"]
            if name == "bifrost" and header:
                cmd += ["-H", f"x-bf-vk: {header}"]
            cmd += [name, entry["url"]]
        elif platform == "codex":
            cmd = ["codex", "mcp", "add", name, "--url", entry["url"]]
        else:
            cmd = ["agy", "mcp", "add"]
            if name == "bifrost" and header:
                cmd += ["--header", f"x-bf-vk: {header}"]
            cmd += [name, entry["url"]]
        if not run(cmd):
            return False
        if platform == "codex" and name == "bifrost" and header:
            return patch_codex_header(codex_toml, header)
        return True
    if name == "codegraph":
        tail = ["codegraph", "--", "codegraph", "serve", "--mcp"]
    else:
        path = expand(entry["args"], home)[0]
        tail = ["--env" if platform != "claude" else "-e", f"HINDSIGHT_MCP_HARNESS={harness}", "hindsight", "--", "node", path]
    if platform == "claude":
        cmd = ["claude", "mcp", "add", "-s", "user", *tail]
    elif platform == "codex":
        cmd = ["codex", "mcp", "add", *tail]
    else:
        cmd = ["agy", "mcp", "add", *tail]
    return run(cmd)


if __name__ == "__main__":
    sys.exit(main())
