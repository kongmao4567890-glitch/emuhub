#!/usr/bin/env python3
"""Generate the Chinese changelog for one EmuHub build.

The notes combine two sources so that every build has a real changelog, even
the scheduled ones that only repackage refreshed data:

* sections of ``CHANGELOG.md`` that did not exist in the previous release;
* a diff of the bundled catalogs against the previous release tag.

``--markdown`` is used as the GitHub Release body. ``--manifest`` receives the
plain-text variant for the in-app dialog, which does not render Markdown.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = "assets/emulators.json"
VERSIONS = "assets/version_catalog.json"
NEWS = "assets/news.json"
CHANGELOG = "CHANGELOG.md"


def previous_text(tag: str, path: str) -> str | None:
    if not tag:
        return None
    result = subprocess.run(
        ["git", "show", f"{tag}:{path}"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    return result.stdout if result.returncode == 0 else None


def previous_json(tag: str, path: str) -> dict | None:
    raw = previous_text(tag, path)
    if raw is None:
        return None
    try:
        value = json.loads(raw)
    except json.JSONDecodeError:
        return None
    return value if isinstance(value, dict) else None


def current_json(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def changelog_sections(text: str) -> list[tuple[str, str]]:
    """Return ``(title, body)`` for every ``## `` section, newest first."""
    parts = re.split(r"^## +(.+)$", text, flags=re.MULTILINE)[1:]
    return [
        (parts[index].strip(), parts[index + 1].strip())
        for index in range(0, len(parts) - 1, 2)
    ]


def emulators(config: dict) -> dict[str, dict]:
    return {
        emulator["id"]: emulator
        for console in config.get("consoles", [])
        for emulator in console.get("emulators", [])
    }


def short_version(value: str) -> str:
    """Abbreviate full commit hashes such as shadPS4's nightly tags."""
    return re.sub(r"\b([0-9a-f]{7})[0-9a-f]{5,33}\b", r"\1", value)


def version_changes(
    old_versions: dict, new_versions: dict, old: dict, new: dict
) -> list[str]:
    changes: list[tuple[str, str]] = []
    seen: set[tuple[str, str]] = set()
    old_entries = old_versions.get("entries", {})
    for emulator_id, entry in new_versions.get("entries", {}).items():
        previous = old_entries.get(emulator_id)
        emulator = new.get(emulator_id)
        # A different source repository is a catalog fix, not a new release.
        if (
            not previous
            or not emulator
            or emulator_id not in old
            or old[emulator_id].get("sourceUrl") != emulator.get("sourceUrl")
        ):
            continue
        before, after = previous.get("version"), entry.get("version")
        if not before or not after or before == after:
            continue
        before, after = short_version(str(before)), short_version(str(after))
        # One repository can back many entries (e.g. Lemuroid per console).
        key = (str(emulator.get("sourceUrl")), after)
        if key in seen:
            continue
        seen.add(key)
        changes.append(
            (str(entry.get("releaseDate") or ""), f"{emulator['name']}：{before} → {after}")
        )
    return [text for _, text in sorted(changes, key=lambda item: item[0], reverse=True)]


def build_sections(tag: str) -> list[tuple[str, list[str]]]:
    sections: list[tuple[str, list[str]]] = []

    current_log = changelog_sections((ROOT / CHANGELOG).read_text(encoding="utf-8"))
    old_log_text = previous_text(tag, CHANGELOG)
    if old_log_text is None:
        # First build with a changelog: the older entries were already shipped.
        fresh = current_log[:1]
    else:
        known = {title for title, _ in changelog_sections(old_log_text)}
        fresh = [item for item in current_log if item[0] not in known]
    for title, body in fresh:
        sections.append((title, section_lines(body)))

    config, old_config = current_json(CONFIG), previous_json(tag, CONFIG)
    if old_config is not None:
        new, old = emulators(config), emulators(old_config)
        console_names = {
            emulator["id"]: console["name"]
            for console in config["consoles"]
            for emulator in console["emulators"]
        }
        added: dict[str, list[str]] = {}
        for emulator_id, emulator in new.items():
            if emulator_id not in old:
                added.setdefault(console_names[emulator_id], []).append(emulator["name"])
        if added:
            total = sum(len(names) for names in added.values())
            sections.append(
                (
                    f"新增条目（{total}）",
                    [f"{console}：{'、'.join(names)}" for console, names in added.items()],
                )
            )
        removed = [
            emulator["name"]
            for emulator_id, emulator in new.items()
            if emulator.get("sourceType") == "removed"
            and old.get(emulator_id, {}).get("sourceType") not in (None, "removed")
        ]
        removed += [e["name"] for key, e in old.items() if key not in new]
        if removed:
            sections.append((f"已下架（{len(removed)}）", ["、".join(removed)]))

        old_versions = previous_json(tag, VERSIONS)
        if old_versions is not None:
            changes = version_changes(old_versions, current_json(VERSIONS), old, new)
            if changes:
                sections.append((f"模拟器版本更新（{len(changes)}）", changes))

    old_news = previous_json(tag, NEWS)
    if old_news is not None:
        known_ids = {article["id"] for article in old_news.get("articles", [])}
        fresh_news = [
            article["title"]
            for article in current_json(NEWS).get("articles", [])
            if article["id"] not in known_ids
        ]
        if fresh_news:
            sections.append((f"新增资讯（{len(fresh_news)}）", fresh_news))

    if not sections:
        sections.append(("本次更新", ["例行重新打包，目录与功能没有变化"]))
    return sections


def limited(lines: list[str], limit: int) -> list[str]:
    if len(lines) <= limit:
        return lines
    return [*lines[:limit], f"……另有 {len(lines) - limit} 条未列出"]


def render_markdown(sections: list[tuple[str, list[str]]]) -> str:
    blocks = [
        f"### {title}\n\n" + "\n".join(f"- {line}" for line in limited(lines, 60))
        for title, lines in sections
    ]
    return "\n\n".join(blocks) + "\n"


def section_lines(body: str) -> list[str]:
    return [
        re.sub(r"^[-*] +", "", line.strip())
        for line in body.splitlines()
        if line.strip()
    ]


def with_recent_highlight(
    sections: list[tuple[str, list[str]]],
) -> list[tuple[str, list[str]]]:
    """Append the newest CHANGELOG section when this build added none.

    Data-only builds are released twice a day, so most users would otherwise
    never see the notes of the feature update that shipped a few builds ago.
    """
    log = changelog_sections((ROOT / CHANGELOG).read_text(encoding="utf-8"))
    if not log or any(title == log[0][0] for title, _ in sections):
        return sections
    title, body = log[0]
    return [*sections, (f"近期重要更新：{title}", section_lines(body))]


def render_plain(sections: list[tuple[str, list[str]]]) -> str:
    blocks = [
        f"【{title}】\n" + "\n".join(f"• {line}" for line in limited(lines, 20))
        for title, lines in sections
    ]
    return "\n\n".join(blocks)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--previous-tag", default="")
    parser.add_argument("--markdown", type=Path)
    parser.add_argument("--manifest", type=Path, help="app-update.json to update")
    args = parser.parse_args()

    sections = build_sections(args.previous_tag)
    markdown = render_markdown(sections)
    if args.markdown:
        args.markdown.write_text(markdown, encoding="utf-8")
    if args.manifest:
        manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
        manifest["notes"] = render_plain(with_recent_highlight(sections))
        args.manifest.write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
    print(markdown)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
