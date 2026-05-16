#!/usr/bin/env python3
"""Apply local compatibility patches to a writable ACE-Step source copy."""

from __future__ import annotations

import argparse
import re
from pathlib import Path


LOAD_DATA_GUARD = """        def load_data(json_file):
            if not json_file:
                return [gr.update()] * 21"""


def replace_once(path: Path, old: str, new: str) -> bool:
    text = path.read_text(encoding="utf-8")
    updated = text.replace(old, new, 1)
    if updated == text:
        return False

    path.write_text(updated, encoding="utf-8")
    return True


def patch_show_download_button(source_root: Path) -> int:
    changes = 0
    patterns = (
        (re.compile(r",\s*show_download_button=True"), ""),
        (re.compile(r"show_download_button=True,\s*"), ""),
        (re.compile(r"show_download_button=True"), ""),
    )

    for path in (source_root / "acestep").rglob("*.py"):
        text = path.read_text(encoding="utf-8")
        updated = text
        for pattern, replacement in patterns:
            updated = pattern.sub(replacement, updated)

        if updated != text:
            path.write_text(updated, encoding="utf-8")
            changes += 1

    return changes


def patch_data_sampler(source_root: Path) -> int:
    path = source_root / "acestep" / "data_sampler.py"
    changes = 0

    changes += int(replace_once(
        path,
        'DEFAULT_ROOT_DIR = "examples/default/input_params"',
        'DEFAULT_ROOT_DIR = Path(__file__).resolve().parent.parent / "examples/default/input_params"',
    ))
    changes += int(replace_once(
        path,
        'ZH_RAP_LORA_ROOT_DIR = "examples/zh_rap_lora/input_params"',
        'ZH_RAP_LORA_ROOT_DIR = Path(__file__).resolve().parent.parent / "examples/zh_rap_lora/input_params"',
    ))

    return changes


def patch_empty_load_selection(source_root: Path) -> bool:
    path = source_root / "acestep" / "ui" / "components.py"
    text = path.read_text(encoding="utf-8")
    if "return [gr.update()] * 21" in text:
        return False

    old = "        def load_data(json_file):"
    if old not in text:
        raise RuntimeError(f"Could not find load_data callback in {path}")

    path.write_text(text.replace(old, LOAD_DATA_GUARD, 1), encoding="utf-8")
    return True


def patch(source_root: Path) -> None:
    source_root = source_root.resolve()
    acestep_dir = source_root / "acestep"
    if not acestep_dir.is_dir():
        raise SystemExit(f"ACE-Step source copy not found: {acestep_dir}")

    show_download_changes = patch_show_download_button(source_root)
    data_sampler_changes = patch_data_sampler(source_root)
    load_guard_changed = patch_empty_load_selection(source_root)

    print(
        "Applied ACE-Step compatibility patches "
        f"(gradio files: {show_download_changes}, "
        f"data sampler edits: {data_sampler_changes}, "
        f"load guard changed: {str(load_guard_changed).lower()})"
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source_root", type=Path)
    args = parser.parse_args()

    patch(args.source_root)


if __name__ == "__main__":
    main()
