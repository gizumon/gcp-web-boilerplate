#!/usr/bin/env python3
"""Stop hook: run `make terraform/fmt` and `make terraform/lint` if Claude modified
.tf files under infrastructure/ in this session."""
import json
import os
import subprocess
import sys

hook_input = json.load(sys.stdin)

project_dir = os.environ.get("CLAUDE_PROJECT_DIR", "")
infra_dir = os.path.join(project_dir, "infrastructure")

if not os.path.isdir(infra_dir):
    sys.exit(0)

transcript_path = hook_input.get("transcript_path", "")
if not transcript_path or not os.path.isfile(transcript_path):
    sys.exit(0)

abs_project = os.path.realpath(project_dir)
abs_infra = os.path.realpath(infra_dir)

# infrastructure/ 配下の .tf ファイルが変更されたか調べる
changed = False
with open(transcript_path) as f:
    for raw in f:
        raw = raw.strip()
        if not raw:
            continue
        try:
            entry = json.loads(raw)
        except json.JSONDecodeError:
            continue

        msg_content = entry.get("message", {}).get("content", [])
        if not isinstance(msg_content, list):
            continue

        for block in msg_content:
            if not isinstance(block, dict) or block.get("type") != "tool_use":
                continue
            if block.get("name") not in ("Edit", "Write", "MultiEdit"):
                continue

            candidates: list[str] = []
            if block["name"] in ("Edit", "Write"):
                fp = block.get("input", {}).get("file_path", "")
                if fp:
                    candidates.append(fp)
            else:
                for edit in block.get("input", {}).get("edits", []):
                    fp = edit.get("file_path", "")
                    if fp:
                        candidates.append(fp)

            for fp in candidates:
                if not fp.endswith(".tf"):
                    continue
                abs_fp = (
                    os.path.realpath(fp)
                    if os.path.isabs(fp)
                    else os.path.realpath(os.path.join(project_dir, fp))
                )
                if abs_fp.startswith(abs_infra + os.sep):
                    changed = True
                    break
            if changed:
                break
        if changed:
            break

if not changed:
    sys.exit(0)

# fmt: 自動修正 (ノンブロッキング)
subprocess.run(
    ["make", "terraform/fmt"],
    cwd=project_dir,
    capture_output=True,
)

# lint: 問題があればブロック
lint_result = subprocess.run(
    ["make", "terraform/lint"],
    cwd=project_dir,
    capture_output=True,
    text=True,
)

if lint_result.returncode != 0:
    output = (lint_result.stdout + lint_result.stderr).strip()
    print(json.dumps({
        "decision": "block",
        "reason": (
            "## terraform lint failed\n\n"
            f"```\n{output}\n```\n\n"
            "Please fix the above issues before finishing."
        ),
    }))

sys.exit(0)
