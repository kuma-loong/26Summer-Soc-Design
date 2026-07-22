#!/usr/bin/env python3
"""Reconstruct the published LAB2 MkDocs pages as Markdown.

The course Git repository is no longer readable, but the generated MkDocs site
is public. This script extracts the semantic article body, converts it back to
Markdown, and downloads every same-site asset referenced by the LAB2 pages.
"""

from __future__ import annotations

import hashlib
import re
import os
from pathlib import Path
from urllib.parse import urljoin, urlparse

import requests
from bs4 import BeautifulSoup, NavigableString, Tag
from markdownify import MarkdownConverter


REPO_ROOT = Path(__file__).resolve().parents[1]
BASE_URL = "https://cpu-design.p.cs-lab.top/"
PAGES = (
    "lab2-A/0-overview",
    "lab2-A/1-pipeline",
    "lab2-A/2-idealpl",
    "lab2-A/3-hazard",
    "lab2-A/4-handleDH",
    "lab2-A/5-handleCH",
    "lab2-A/6-ifetch",
    "lab2-A/7-step",
    "lab2-B/0-overview",
    "lab2-B/1-sysbus",
    "lab2-B/2-ioitf",
    "lab2-B/3-step",
    "lab2-B/4-bus_impl",
    "lab2-B/5-ioupg",
    "lab2-B/6-ioitf_impl",
    "lab2-B/7-llama",
)


def code_language(text: str) -> str:
    if re.search(r"(?m)^\s*(`timescale|`include|module\s+\w+|always\s*@)", text):
        return "verilog"
    if re.search(r"(?m)^\s*(#include|typedef\s+|int\s+main\s*\()", text):
        return "c"
    if re.search(r"(?m)^\s*(from\s+\w+\s+import|import\s+\w+|def\s+\w+\()", text):
        return "python"
    if re.search(r"(?m)^\s*(make(?:\s|$)|cd\s+|git\s+|\.\/|sudo\s+)", text):
        return "bash"
    return ""


class GuideConverter(MarkdownConverter):
    def convert_div(self, el: Tag, text: str, parent_tags: set[str]) -> str:
        classes = set(el.get("class", []))
        if "admonition" in classes:
            kind = next((x for x in classes if x != "admonition"), "note")
            title = el.select_one(":scope > .admonition-title")
            title_text = title.get_text(" ", strip=True) if title else ""
            body_parts = []
            for child in el.children:
                if child is title:
                    continue
                if isinstance(child, NavigableString):
                    body_parts.append(str(child))
                elif isinstance(child, Tag):
                    body_parts.append(self.process_tag(child, parent_tags=parent_tags | {"div"}))
            body = "".join(body_parts).strip()
            body = "\n".join(("    " + line if line else "") for line in body.splitlines())
            heading = f'!!! {kind} "{title_text}"' if title_text else f"!!! {kind}"
            return f"\n\n{heading}\n\n{body}\n\n"

        if "tabbed-set" in classes:
            labels = [x.get_text(" ", strip=True) for x in el.select(":scope > .tabbed-labels > label")]
            blocks = el.select(":scope > .tabbed-content > .tabbed-block")
            parts = []
            for label, block in zip(labels, blocks):
                converted = "".join(
                    self.process_tag(x, parent_tags=parent_tags | {"div"})
                    if isinstance(x, Tag)
                    else str(x)
                    for x in block.children
                ).strip()
                converted = "\n".join(("    " + line if line else "") for line in converted.splitlines())
                parts.append(f'=== "{label}"\n\n{converted}')
            return "\n\n" + "\n\n".join(parts) + "\n\n"

        return text

    def convert_table(self, el: Tag, text: str, parent_tags: set[str]) -> str:
        if "highlighttable" in el.get("class", []):
            code = el.select_one("td.code pre code")
            if code:
                return self._code_fence(code.get_text())
        # Keep complex rowspan/colspan tables losslessly as Markdown-compatible HTML.
        if el.select("[rowspan], [colspan], col"):
            return "\n\n" + str(el) + "\n\n"
        return super().convert_table(el, text, parent_tags)

    def convert_pre(self, el: Tag, text: str, parent_tags: set[str]) -> str:
        if el.find_parent("td", class_="linenos"):
            return ""
        code = el.find("code")
        return self._code_fence((code or el).get_text())

    @staticmethod
    def _code_fence(text: str) -> str:
        text = text.strip("\n")
        fence = "````" if "```" in text else "```"
        return f"\n\n{fence}{code_language(text)}\n{text}\n{fence}\n\n"


def clean_article(article: Tag) -> None:
    for image in article.select(".admonition-title img.twemoji"):
        image.decompose()
    for script in article.find_all("script"):
        if str(script.get("type", "")).startswith("math/tex"):
            value = script.get_text().strip()
            replacement = f"$${value}$$" if "mode=display" in script.get("type", "") else f"${value}$"
            script.replace_with(NavigableString(replacement))
        else:
            script.decompose()
    for empty in article.select("input.md-toggle"):
        empty.decompose()


def normalize_markdown(text: str) -> str:
    text = text.replace("\xa0", " ")
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{4,}", "\n\n\n", text)
    return text.strip() + "\n"


def main() -> None:
    session = requests.Session()
    session.trust_env = False  # Ignore stale machine-wide localhost proxy settings.
    session.headers["User-Agent"] = "soc-design-course-guide-archiver/1.0"
    assets: dict[str, Path] = {}
    archived_paths: set[Path] = set()

    for page in PAGES:
        page_url = urljoin(BASE_URL, page + "/")
        destination = REPO_ROOT / "docs" / f"{page}.md"
        response = session.get(page_url, timeout=30)
        response.raise_for_status()
        soup = BeautifulSoup(response.text, "html.parser")
        article = soup.select_one("article.md-content__inner")
        if article is None:
            raise RuntimeError(f"No article body found at {page_url}")

        nodes = [(x, "src") for x in article.select("[src]")]
        nodes += [(x, "href") for x in article.select("[href]")]
        for node, attribute in nodes:
            reference = node.get(attribute)
            if not reference or reference.startswith(("#", "mailto:")):
                continue
            asset_url = urljoin(page_url, reference)
            parsed = urlparse(asset_url)
            if parsed.netloc != urlparse(BASE_URL).netloc:
                continue
            relative = parsed.path.lstrip("/")
            if "/assets/" in "/" + relative:
                target = REPO_ROOT / "docs" / relative
                assets[asset_url] = target
            elif attribute == "href":
                route = relative.rstrip("/")
                target = REPO_ROOT / "docs" / (route + ".md" if route else "index.md")
            else:
                continue
            local_reference = os.path.relpath(target, destination.parent).replace("\\", "/")
            if parsed.fragment:
                local_reference += "#" + parsed.fragment
            node[attribute] = local_reference

        clean_article(article)
        markdown = GuideConverter(
            heading_style="ATX",
            bullets="-",
            strong_em_symbol="*",
            escape_asterisks=False,
            escape_underscores=False,
        ).convert_soup(article)
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(normalize_markdown(markdown), encoding="utf-8", newline="\n")
        archived_paths.add(destination)
        print(f"page  {destination.relative_to(REPO_ROOT)}")

    for asset_url, destination in sorted(assets.items(), key=lambda item: str(item[1])):
        response = session.get(asset_url, timeout=60)
        response.raise_for_status()
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(response.content)
        archived_paths.add(destination)
        print(f"asset {destination.relative_to(REPO_ROOT)} ({len(response.content)} bytes)")

    manifest = REPO_ROOT / "materials" / "lab2" / "SHA256SUMS"
    manifest.parent.mkdir(parents=True, exist_ok=True)
    lines = []
    for path in sorted(archived_paths, key=lambda item: item.as_posix()):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        relative = path.relative_to(REPO_ROOT).as_posix()
        lines.append(f"{digest}  {relative}")
    manifest.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"hash  {manifest.relative_to(REPO_ROOT)} ({len(lines)} files)")


if __name__ == "__main__":
    main()
