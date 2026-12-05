"""Check all three root/reference contracts across public, legacy and feature-on builds."""
from pathlib import Path
import re
import sys

repo, public, legacy, enabled = map(Path, sys.argv[1:])
guides = {"writing", "research", "skills", "review", "memory", "delegation"}
platforms = {
    "claude": ("CLAUDE.md", "~/.claude", "general-purpose"),
    "codex": ("AGENTS.md", "~/.codex", "default"),
    "antigravity": ("GEMINI.md", "~/.gemini/config", "self"),
}
persona = (repo / "src/prompt/partials/persona.md").read_bytes()
for build in (public, legacy, enabled):
    assert (build / "orca/yumi-persona.md").read_bytes() == persona
    assert not list((build / "antigravity/rules").glob("*.md"))
    for platform, (filename, home, fallback) in platforms.items():
        directory = build / platform
        root = (directory / filename).read_text()
        docs = directory / "docs/yumi"
        expected = guides if build == enabled else guides | {"persona"}
        assert {p.name for p in docs.iterdir()} == {g + ".md" for g in expected}
        links = re.findall(r"\[([^\]]+)\]\(([^)]+)\)", root.split("## Reference Guides\n")[1])
        assert sorted(links) == sorted((g+".md", home+"/docs/yumi/"+g+".md") for g in expected)
        assert not re.search(r"(?m)^@|\{\{", root)
        assert "User's goal > Clarity" in root and "繁體中文（台灣）" in root
        for term in ("Orca Task/Dispatch", "SOUL.md", "MEMORY.md", "--query-help",
                     "public retrieval", "raw HTTP", "local read-only", "Confirm first"):
            assert term in root, (platform, term)
        assert root.startswith("# Engineering Guidelines" if build == enabled else "# Yumi")
        if build != enabled:
            assert (docs / "persona.md").read_bytes() == persona
        else:
            assert not re.search(r"公主病|Princess Syndrome|Baby|\bpersona\b", root, re.I)
        text = {g: (docs / (g+".md")).read_text() for g in guides}
        assert all("{{" not in v and "trigger: always_on" not in v for v in text.values())
        assert ("--login" in root) == (build != public)
        assert ("review from" in root) == (build == enabled)
        assert ("## Review by Reviewer" in text["review"]) == (build == enabled)
        assert ("bifrost.example.com" in text["research"]) == (build == enabled)
        assert "recorded `ref`" in text["skills"] and "not a registered agent type" in text["skills"]
        assert "hindsight_search_pages" in text["memory"] and "hindsight_read_page" in text["memory"]
        assert ("bank `team`" in text["memory"]) == (build == enabled)
        delegation = text["delegation"]
        assert "same directory and model" in delegation and "coordinator spec gap" in delegation
        has_worker = build == enabled and platform != "codex"
        assert ("## Execution by Codex" in delegation) == has_worker
        if has_worker:
            for term in ("send that work through Execution by Codex first", "MUST NOT DO",
                         "read-only", "same package once", "never retry a quota error",
                         "--agent codex", "target project worktree", "codex exec -C <repo> -s workspace-write"):
                assert term in delegation, term
            assert fallback in delegation
        elif platform != "codex":
            assert f"fall back to `{fallback}` and say so" in delegation
        if platform == "antigravity":
            assert "removes only those native edit tools" in delegation and "run_command" in delegation
            assert len(root.encode()) <= 24000
