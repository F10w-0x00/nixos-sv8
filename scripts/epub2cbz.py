#!/usr/bin/env python3
"""Losslessly repackage manga EPUB files into CBZ archives in exact reading order."""

from __future__ import annotations

import argparse
import os
import posixpath
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp", ".avif"}


def natural_key(text: str) -> list[int | str]:
    return [int(tok) if tok.isdigit() else tok.lower() for tok in re.split(r"(\d+)", text)]


def local_name(tag: str) -> str:
    return tag.split("}", 1)[-1].lower()


def is_image_path(path: str) -> bool:
    return Path(path).suffix.lower() in IMAGE_EXTS


class _ImageRefParser(HTMLParser):
    """Extract <img> and SVG <image> targets in document order.

    Each entry is a list of (attr_name, href) candidates so Kmoe's unrotated
    full-resolution `kimageraw` spread is preferred over the 90-degree rotated
    e-ink `src` image whenever present.
    """

    def __init__(self) -> None:
        super().__init__()
        self.refs: list[list[tuple[str, str]]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        name = tag.lower().split(":")[-1]
        attr_map = {k.lower(): (v or "") for k, v in attrs}
        if name == "img":
            cands = [(k, v) for k in ("kimageraw", "src") if (v := attr_map.get(k, "").strip())]
            if cands:
                self.refs.append(cands)
        elif name == "image":
            cands = [(k, v) for k in ("xlink:href", "href") if (v := attr_map.get(k, "").strip())]
            if cands:
                self.refs.append(cands)


def resolve_zip_member(
    base_dir: str,
    href: str,
    exact_map: dict[str, str],
    lower_map: dict[str, str],
) -> str | None:
    clean = unquote(href.split("#", 1)[0].split("?", 1)[0]).strip()
    if not clean or "://" in clean or clean.startswith("data:"):
        return None
    if clean.startswith("/"):
        joined = posixpath.normpath(clean.lstrip("/"))
    else:
        joined = posixpath.normpath(posixpath.join(base_dir, clean)) if base_dir else posixpath.normpath(clean)
    joined = joined.lstrip("./")
    if joined in exact_map:
        return exact_map[joined]
    return lower_map.get(joined.lower())


def find_opf_path(zf: zipfile.ZipFile, exact_map: dict[str, str], lower_map: dict[str, str]) -> str | None:
    container = exact_map.get("META-INF/container.xml") or lower_map.get("meta-inf/container.xml")
    if container:
        try:
            root = ET.fromstring(zf.read(container))
            for elem in root.iter():
                if local_name(elem.tag) == "rootfile":
                    fp = elem.attrib.get("full-path", "").strip()
                    resolved = resolve_zip_member("", fp, exact_map, lower_map)
                    if resolved:
                        return resolved
        except ET.ParseError:
            pass
    opfs = sorted((n for n in exact_map.values() if n.lower().endswith(".opf")), key=natural_key)
    return opfs[0] if opfs else None


def extract_ordered_images(zf: zipfile.ZipFile) -> tuple[list[str], int]:
    names = [n for n in zf.namelist() if not n.endswith("/")]
    exact_map = {n.lstrip("./"): n for n in names}
    lower_map = {k.lower(): v for k, v in exact_map.items()}

    ordered: list[str] = []
    seen: set[str] = set()
    raw_upgrades = 0

    def add_image(member: str | None) -> bool:
        if member and is_image_path(member) and member not in seen:
            seen.add(member)
            ordered.append(member)
            return True
        return False

    opf_path = find_opf_path(zf, exact_map, lower_map)
    cover_candidate: str | None = None

    if opf_path:
        opf_dir = posixpath.dirname(opf_path)
        try:
            root = ET.fromstring(zf.read(opf_path))
        except ET.ParseError:
            root = None

        if root is not None:
            manifest: dict[str, tuple[str, str, str]] = {}
            cover_id: str | None = None
            spine_ids: list[str] = []

            for elem in root.iter():
                lname = local_name(elem.tag)
                if lname == "meta" and elem.attrib.get("name", "").lower() == "cover":
                    cover_id = elem.attrib.get("content", "").strip() or cover_id
                elif lname == "item":
                    item_id = elem.attrib.get("id", "")
                    href = elem.attrib.get("href", "")
                    mtype = elem.attrib.get("media-type", "").lower()
                    props = elem.attrib.get("properties", "").lower()
                    if item_id and href:
                        manifest[item_id] = (href, mtype, props)
                    if "cover-image" in props.split():
                        cover_candidate = resolve_zip_member(opf_dir, href, exact_map, lower_map)
                elif lname == "itemref":
                    idref = elem.attrib.get("idref", "")
                    if idref:
                        spine_ids.append(idref)

            if not cover_candidate and cover_id and cover_id in manifest:
                cover_candidate = resolve_zip_member(opf_dir, manifest[cover_id][0], exact_map, lower_map)

            for idref in spine_ids:
                item = manifest.get(idref)
                if not item:
                    continue
                href, mtype, _ = item
                member = resolve_zip_member(opf_dir, href, exact_map, lower_map)
                if not member:
                    continue
                if mtype.startswith("image/") or is_image_path(member):
                    add_image(member)
                    continue
                if "html" in mtype or Path(member).suffix.lower() in {".xhtml", ".html", ".htm"}:
                    try:
                        html_text = zf.read(member).decode("utf-8", errors="replace")
                    except KeyError:
                        continue
                    parser = _ImageRefParser()
                    parser.feed(html_text)
                    html_dir = posixpath.dirname(member)
                    for cands in parser.refs:
                        for attr_name, ref in cands:
                            img_member = resolve_zip_member(html_dir, ref, exact_map, lower_map)
                            if img_member and is_image_path(img_member):
                                if add_image(img_member) and attr_name == "kimageraw":
                                    raw_upgrades += 1
                                break

    if cover_candidate and is_image_path(cover_candidate) and cover_candidate not in seen:
        ordered.insert(0, cover_candidate)
        seen.add(cover_candidate)

    # Fallback: non-standard EPUB without usable spine/HTML references
    if not ordered:
        imgs = [n for n in names if is_image_path(n)]
        imgs.sort(key=lambda p: (0 if "cover" in Path(p).stem.lower() else 1, natural_key(p)))
        ordered = imgs

    return ordered, raw_upgrades


def convert_one(epub_path: Path, out_dir: Path | None, force: bool, delete: bool) -> str:
    target_dir = out_dir if out_dir is not None else epub_path.parent
    cbz_path = target_dir / f"{epub_path.stem}.cbz"

    if cbz_path.exists() and not force:
        print(f"[跳过] 已存在: {cbz_path}")
        return "skipped"

    target_dir.mkdir(parents=True, exist_ok=True)
    tmp_path = target_dir / f".{epub_path.stem}.cbz.tmp.{os.getpid()}"

    try:
        with zipfile.ZipFile(epub_path, "r") as zin:
            images, raw_upgrades = extract_ordered_images(zin)
            if not images:
                print(f"[失败] 未找到有效图片: {epub_path}", file=sys.stderr)
                return "failed"

            width = max(4, len(str(len(images))))
            # ZIP_STORED: 漫画图片本身已压缩，仅无损打包可实现零画质损失与极速转换
            with zipfile.ZipFile(tmp_path, "w", compression=zipfile.ZIP_STORED) as zout:
                for idx, member in enumerate(images, start=1):
                    ext = Path(member).suffix.lower() or ".jpg"
                    zout.writestr(f"{idx:0{width}d}{ext}", zin.read(member))

        os.replace(tmp_path, cbz_path)
    except (zipfile.BadZipFile, OSError) as exc:
        print(f"[失败] {epub_path}: {exc}", file=sys.stderr)
        return "failed"
    finally:
        if tmp_path.exists():
            try:
                tmp_path.unlink()
            except OSError:
                pass

    size_mb = cbz_path.stat().st_size / (1024 * 1024)
    extra = f", 含 {raw_upgrades} 张满血跨页原图" if raw_upgrades else ""
    msg = f"[完成] {epub_path.name} -> {cbz_path.name} ({len(images)} 页{extra}, {size_mb:.1f} MiB)"
    if delete:
        epub_path.unlink()
        msg += " [已删原文件]"
    print(msg)
    return "ok"


def collect_inputs(raw_paths: list[str]) -> list[Path]:
    files: list[Path] = []
    seen: set[Path] = set()
    for raw in raw_paths:
        p = Path(raw).expanduser()
        if p.is_dir():
            for child in sorted(p.iterdir(), key=lambda x: natural_key(x.name)):
                if child.is_file() and child.suffix.lower() == ".epub":
                    resolved = child.resolve()
                    if resolved not in seen:
                        seen.add(resolved)
                        files.append(child)
        elif p.is_file():
            resolved = p.resolve()
            if resolved not in seen:
                seen.add(resolved)
                files.append(p)
        else:
            print(f"[警告] 路径不存在，已跳过: {raw}", file=sys.stderr)
    return files


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="epub2cbz",
        description="按 EPUB 真实阅读页序无损重打包漫画为 CBZ（零画质损失、自动还原 Kmoe 未旋转原图跨页）",
        epilog=(
            "示例:\n"
            "  epub2cbz 卷01.epub            # 转换单卷，保留原 epub\n"
            "  epub2cbz -d *.epub            # 批量转换当前目录全部 epub，成功后删原文件\n"
            "  epub2cbz -d ~/Downloads/魂环   # 转换整个文件夹里的 epub"
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("paths", nargs="+", help="一个或多个 .epub 文件，或包含 .epub 的目录")
    parser.add_argument("-d", "--delete", action="store_true", help="转换成功并落盘后自动删除原 .epub 文件")
    parser.add_argument("-o", "--out-dir", type=Path, default=None, help="指定输出目录（默认与原文件同目录）")
    parser.add_argument("-f", "--force", action="store_true", help="覆盖已存在的同名 .cbz 文件")
    args = parser.parse_args(argv)

    targets = collect_inputs(args.paths)
    if not targets:
        print("未找到可转换的 .epub 文件。", file=sys.stderr)
        return 1

    counts = {"ok": 0, "skipped": 0, "failed": 0}
    for epub in targets:
        res = convert_one(epub, args.out_dir, args.force, args.delete)
        counts[res] += 1

    if len(targets) > 1:
        print(
            f"汇总: 成功 {counts['ok']} / 跳过 {counts['skipped']} / 失败 {counts['failed']}"
        )
    return 0 if counts["failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
