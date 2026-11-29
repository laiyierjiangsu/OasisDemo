"""Oasis official documentation: local metadata index, live document retrieval.

Python 3.9+, standard library only. Run from any directory.
"""
import argparse
from datetime import datetime, timezone, timedelta
import json
from pathlib import Path
import re
import sys
import urllib.request

BASE = Path(__file__).resolve().parent
ROOT = BASE.parent
ORIGIN = "https://developer.gp.qq.com"
CATEGORIES = {"wiki": "oasiswikiweb", "api": "oasisapiweb"}


def request(endpoint, payload):
    req = urllib.request.Request(
        f"{ORIGIN}/user/docssvr/{endpoint}",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest",
                 "Referer": f"{ORIGIN}/oasiswikiweb/"},
    )
    with urllib.request.urlopen(req, timeout=60) as response:
        result = json.loads(response.read().decode("utf-8-sig"))
    if result.get("code") != 0 or not isinstance(result.get("data"), dict):
        raise ValueError(f"Official endpoint failed: {result.get('code')} {result.get('msg', '')}")
    return result["data"]


def now():
    return datetime.now(timezone(timedelta(hours=8))).isoformat(timespec="seconds")


def flatten(nodes, category, parents=()):
    if not isinstance(nodes, list):
        raise ValueError("Invalid tree: items/children must be a list")
    for node in nodes:
        if node.get("hidden"):
            continue
        name = node.get("name", "").strip()
        if not name or "\ufffd" in name:
            raise ValueError("Invalid or damaged title in official tree")
        if node.get("type") == "file":
            doc_id = node.get("path_hash", "")
            if not re.fullmatch(r"[A-Za-z0-9_-]+", doc_id):
                raise ValueError(f"Invalid document ID: {doc_id!r}")
            title = node.get("title") or name
            yield {"category": category, "id": doc_id, "title": title,
                   "name": name, "section": " / ".join(parents),
                   "source_path": node.get("path", ""),
                   "url": f"{ORIGIN}/{CATEGORIES[category]}/#/?path_hash={doc_id}"}
        elif node.get("type") != "dir":
            raise ValueError(f"Unknown tree node type: {node.get('type')!r}")
        yield from flatten(node.get("children", []), category, parents + (name,))


def read_index():
    return json.loads((BASE / "index.json").read_text(encoding="utf-8"))


def key(row):
    return row["category"] + ":" + row["id"]


def write_atomic(path, content):
    # All staging files stay inside the project's designated temporary directory.
    import tempfile
    temp_dir = ROOT / ".ai_tmp" / "oasis-kb"
    temp_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=temp_dir,
                                     delete=False, suffix=".tmp") as file:
        temp_path = Path(file.name)
        file.write(content)
    try:
        temp_path.replace(path)
    finally:
        temp_path.unlink(missing_ok=True)


def sync(args):
    rows = []
    for category in CATEGORIES:
        data = request("GetTree", {"category": category})
        items = list(flatten(data.get("items"), category))
        if not items:
            raise ValueError(f"Empty {category} tree; previous index preserved")
        rows.extend(items)
    rows.sort(key=lambda row: (row["category"], row["source_path"], row["id"]))
    fresh = {key(row): row for row in rows}
    if len(fresh) != len(rows):
        raise ValueError("Duplicate document IDs; previous index preserved")
    previous = read_index() if (BASE / "index.json").exists() else {"documents": []}
    old = {key(row): row for row in previous["documents"]}
    removed = sorted(old.keys() - fresh.keys())
    # Guard per category too: a truncated successful response must not erase the catalog.
    for category in CATEGORIES:
        old_keys = {k for k, row in old.items() if row["category"] == category}
        if old_keys and len(old_keys - fresh.keys()) / len(old_keys) > 0.2 and not args.allow_large_removal:
            raise ValueError(f"Over 20% of {category} entries removed; inspect website before --allow-large-removal")
    changes = {"added": sorted(fresh.keys() - old.keys()), "removed": removed,
               "changed": sorted(k for k in old.keys() & fresh.keys() if old[k] != fresh[k])}
    index = {"schema_version": 1, "synced_at": now(), "source": ORIGIN,
             "scope": "visible wiki + api tree metadata; no document bodies",
             "counts": {c: sum(r["category"] == c for r in rows) for c in CATEGORIES},
             "changes_since_previous_sync": changes, "documents": rows}
    # index.json is authoritative; INDEX.md is only a regenerated reading aid.
    write_atomic(BASE / "index.json", json.dumps(index, ensure_ascii=False, indent=2) + "\n")
    render(index)
    print(f"Synced {len(rows)} documents: {index['counts']}")
    print(f"Added {len(changes['added'])}; changed {len(changes['changed'])}; removed {len(removed)}")


def render(index):
    lines = ["# 官方文档目录", "", f"目录同步时间：{index['synced_at']}", "",
             "自动生成，请勿手改。只含目录元数据，未读取正文；以 index.json 为准。", ""]
    section = None
    for row in index["documents"]:
        group = (row["category"], row["section"])
        if section != group:
            lines.extend([f"## {group[0]} / {group[1] or '根目录'}", ""])
            section = group
        title = row["title"].replace("[", "\\[").replace("]", "\\]")
        lines.append(f"- [{title}]({row['url']}) · `{key(row)}`")
    write_atomic(BASE / "INDEX.md", "\n".join(lines) + "\n")


def search(args):
    index = read_index()
    groups = json.loads((BASE / "keywords.json").read_text(encoding="utf-8"))["groups"]
    terms = list(dict.fromkeys(t.casefold() for t in args.terms))
    if any(not t.strip() for t in terms):
        raise ValueError("Search keywords must not be empty")
    expanded = set(terms)
    for group in groups:
        if any(term in str(word).casefold() for term in terms for word in group):
            expanded.update(word.casefold() for word in group)
    # Project notes are independent of generated official metadata and survive sync.
    # Search their full text; exclude the guide and blank template.
    if not args.category or args.category == "project":
        notes = []
        for path in sorted((BASE / "Lessons").glob("*.md")):
            if path.name in {"README.md", "TEMPLATE.md"}:
                continue
            content = path.read_text(encoding="utf-8")
            title_match = re.search(r"^# (.+)$", content, re.MULTILINE)
            title = title_match.group(1) if title_match else path.stem
            text = content.casefold()
            score = sum(10 + (20 if term in title.casefold() else 0) for term in terms if term in text)
            score += sum(1 for term in expanded - set(terms) if term in text)
            if score:
                status = re.search(r"^状态：(.+)$", content, re.MULTILINE)
                notes.append((score, title, path, status.group(1) if status else "未标注"))
        notes.sort(key=lambda note: (-note[0], note[2].name))
        print(f"Project notes | matches: {len(notes)} | showing: {min(args.limit, len(notes))}")
        for score, title, path, status in notes[:args.limit]:
            print(f"\n[project:{path.stem}] {title}\n  状态：{status}\n  {path}")
        if args.category == "project":
            return
    matches = []
    for row in index["documents"]:
        if args.category and row["category"] != args.category:
            continue
        title = (row["title"] + " " + row["name"]).casefold()
        text = (title + " " + row["section"] + " " + row["source_path"] + " " + row["id"]).casefold()
        score = sum(10 + (20 if term in title else 0) for term in terms if term in text)
        score += sum(1 + (2 if term in title else 0) for term in expanded - set(terms) if term in text)
        if score:
            matches.append((score, row))
    matches.sort(key=lambda entry: (-entry[0], entry[1]["source_path"]))
    print(f"Index: {index['synced_at']} | matches: {len(matches)} | showing: {min(args.limit, len(matches))}")
    for score, row in matches[:args.limit]:
        print(f"\n[{key(row)}] {row['title']}\n  {row['section']}\n  {row['url']}")
    if not matches:
        print("No title/path match. This does NOT mean the API is absent; use official full-text search or sync the index.")


def fetch(args):
    rows = [r for r in read_index()["documents"] if r["id"] == args.id
            and (not args.category or r["category"] == args.category)]
    if len(rows) != 1:
        raise ValueError("Document ID missing or ambiguous; search first and specify --category")
    row = rows[0]
    data = request("GetDocument", {"category": row["category"], "path_hash": row["id"]})
    markdown = data.get("markdown")
    if not isinstance(markdown, str) or not markdown.strip() or "\ufffd" in markdown:
        raise ValueError("Document body missing or encoding invalid; no local body written")
    if data.get("path_hash") != row["id"] or data.get("category") != row["category"]:
        raise ValueError("Document response does not match requested ID/category")
    timestamp = now()
    content = f"来源：{row['url']}\n读取时间：{timestamp}\n\n{markdown}\n"
    target = ROOT / ".ai_tmp" / "oasis-kb" / f"{row['category']}-{row['id']}.md"
    target.parent.mkdir(parents=True, exist_ok=True)
    write_atomic(target, content)
    print(f"{row['title']}\n{target}\n{row['url']}\nFetched: {timestamp}")


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    command = commands.add_parser("sync", help="Refresh metadata only; no document body downloads")
    command.add_argument("--allow-large-removal", action="store_true")
    command.set_defaults(run=sync)
    command = commands.add_parser("search", help="Offline project-note full text first, then official title/path search")
    command.add_argument("terms", nargs="+")
    command.add_argument("--category", choices=["project", *CATEGORIES])
    command.add_argument("--limit", type=int, default=15)
    command.set_defaults(run=search)
    command = commands.add_parser("fetch", help="Read one current official document into .ai_tmp")
    command.add_argument("id")
    command.add_argument("--category", choices=CATEGORIES)
    command.set_defaults(run=fetch)
    args = parser.parse_args()
    if getattr(args, "limit", 1) < 1:
        parser.error("--limit must be positive")
    try:
        args.run(args)
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
