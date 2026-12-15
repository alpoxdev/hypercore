#!/usr/bin/env bash
# check-skill-harness.sh — enforce multi-agent portability and weak-model
# workflow-compliance harness contracts across Hypercore skills.
#
# Usage:
#   bash scripts/check-skill-harness.sh [--root <skills-dir>] [--skill <name> ...]
#
# Enforces four invariants on every selected skill (<skills-dir>/<name>):
#   (a) Required sections and weak-model harness blocks in canonical SKILL.md:
#       - All 15 structural sections and the four-line top summary
#       - Trigger-first description with positive and negative boundaries
#       - Shared skill-common-rules.md reference
#       - Numbered workflow with Done when, Why not skip, and a disk-state Resume rule
#       - A binary checklist (3–7 items) with a rollback target for each item
#       - At least 3 Bad -> Good examples and 4 validation checkboxes
#   (b) No environment-specific references outside runtime/provider allowlists.
#   (c) Local Markdown, sibling skill, and instructions paths resolve.
#   (d) Canonical SKILL.md has at most 300 lines and 22,000 characters (~5,500 tokens).
#
# Exit codes: 0 ok, 1 validation failure, 2 usage/configuration error.
set -uo pipefail

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)
REPO_ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)

ROOT_DIR=$REPO_ROOT/skills
SELECTED_SKILLS=()
SHOW_HELP=0

print_help() {
  sed -n '2,35p' "$0" | sed 's/^# \{0,1\}//'
}

while [ "$#" -gt 0 ]; do
  case $1 in
    --root)
      if [ "$#" -lt 2 ] || [ -z "$2" ] || [ "${2#--}" != "$2" ]; then
        printf 'skill harness: --root requires a directory\n' >&2
        exit 2
      fi
      ROOT_DIR=$2
      shift 2
      ;;
    --skill)
      if [ "$#" -lt 2 ] || [ -z "$2" ] || [ "${2#--}" != "$2" ]; then
        printf 'skill harness: --skill requires a skill name\n' >&2
        exit 2
      fi
      SELECTED_SKILLS+=("$2")
      shift 2
      ;;
    -h|--help)
      SHOW_HELP=1
      shift
      ;;
    *)
      printf 'skill harness: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if [ "$SHOW_HELP" -eq 1 ]; then
  print_help
  exit 0
fi

if [ ! -d "$ROOT_DIR" ]; then
  printf 'skill harness: skills root is not a directory: %s\n' "$ROOT_DIR" >&2
  exit 2
fi

if ! command -v python3 >/dev/null 2>&1; then
  printf 'skill harness: python3 is required\n' >&2
  exit 2
fi

python3 - "$REPO_ROOT" "$ROOT_DIR" ${SELECTED_SKILLS[@]+"${SELECTED_SKILLS[@]}"} <<'PY'
import os
import re
import sys
import urllib.parse

repo_root = os.path.abspath(sys.argv[1])
skills_root = os.path.abspath(sys.argv[2])
selected = sys.argv[3:]

MAX_LINES = 300
MAX_TOKENS = 5500
MAX_EN_CHARS = 22000   # 5,500 est. tokens at ~4.0 chars/token
MAX_DESC_CHARS = 850

REQUIRED_SECTIONS = [
    "output_language",
    "purpose",
    "routing_rule",
    "instruction_contract",
    "activation_examples",
    "trigger_conditions",
    "skill_architecture",
    "loop_policy",
    "language_and_translation_default",
    "reference_routing",
    "support_file_read_order",
    "workflow",
    "required",
    "forbidden",
    "validation",
]

# Files allowed to mention runtime-specific tool names because their purpose is
# runtime tool mapping, host adapter documentation, or skill-authoring examples.
TOOL_LEAK_ALLOWLIST_PATTERNS = [
    re.compile(r"^hyper/references/runtime-tool-map(\.ko)?\.md$"),
    re.compile(r"^hyper/references/routing-examples(\.ko)?\.md$"),
    re.compile(r"^hyper-skill/references/(official|local)/.*\.md$"),
    re.compile(r"^hyper-skill/rules/(skill-anatomy|trigger-design|resource-placement|anti-patterns|self-containment)(\.ko)?\.md$"),
    re.compile(r"^hyper-handoff/references/agent-support(\.ko)?\.md$"),
    re.compile(r"^hyper-mcp/(references/host-integration|rules/mcp-workflow)(\.ko)?\.md$"),
    re.compile(r"^hyper-documentation/(references/memory/evidence-ledger|rules/(agents-md|docs|memory|readme)/.*|rules/mode-routing.*)(\.ko)?\.md$"),
    re.compile(r"^hyper-imagegen/references/runtime-capability-and-drift(\.ko)?\.md$"),
    re.compile(r"^hyper-interview/references/runtime-invocation(\.ko)?\.md$"),
]

FORBIDDEN_TOOL_RES = [
    ("rule:// URI", re.compile(r"rule://")),
    ("skill:// URI", re.compile(r"skill://")),
    ("/skill: command", re.compile(r"/skill:[a-z0-9_-]+")),
    ("AskUserQuestion tool", re.compile(r"\bAskUserQuestion\b")),
    ("TodoWrite tool", re.compile(r"\bTodoWrite\b")),
    ("invoke_subagent tool", re.compile(r"\binvoke_subagent\b")),
    ("ask_question tool", re.compile(r"\bask_question\b")),
    ("run_workflow tool", re.compile(r"\brun_workflow\b")),
    ("spawn_agent tool", re.compile(r"\bspawn_agent\b")),
    ("gpt-image-2.6-sunburst model lock", re.compile(r"gpt-image-2\.6-sunburst")),
    ("$hyper-* runtime invocation", re.compile(r"\$hyper-[a-z0-9-]+")),
    ("repo-root skills/hyper-*/ path", re.compile(r"(?<![A-Za-z0-9_.-])skills/hyper-[a-z0-9-]+/")),
]

TAG_LINE_RE = re.compile(r"^(</?[a-z][a-z0-9_]*>)[ \t]*$", re.IGNORECASE)
FENCE_RE = re.compile(r"^[ \t]{0,3}(`{3,}|~{3,})")
MD_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:[ \t]+\"[^\"]*\")?\)")
SIBLING_REF_RE = re.compile(r"`\.\./([a-z0-9][a-z0-9-]*)/SKILL(?:\.ko)?\.md`")
INSTR_REF_RE = re.compile(r"`(instructions/[A-Za-z0-9_./-]+\.md)`")


def is_allowlisted_for_tool_leaks(rel_from_skills):
    return any(p.match(rel_from_skills) for p in TOOL_LEAK_ALLOWLIST_PATTERNS)


def strip_fences_with_lines(lines):
    out = []
    in_fence = False
    fence_char = ""
    fence_len = 0
    for idx, line in enumerate(lines, start=1):
        m = FENCE_RE.match(line)
        if m:
            tok = m.group(1)
            if not in_fence:
                in_fence = True
                fence_char = tok[0]
                fence_len = len(tok)
                continue
            elif tok[0] == fence_char and len(tok) >= fence_len:
                in_fence = False
                fence_char = ""
                fence_len = 0
                continue
        if not in_fence:
            out.append((idx, line))
    return out


def parse_frontmatter(lines):
    if not lines or lines[0].rstrip("\r") != "---":
        return {}, 0
    end_idx = None
    for i in range(1, len(lines)):
        if lines[i].rstrip("\r") == "---":
            end_idx = i
            break
    if end_idx is None:
        return {}, 0
    data = {}
    for line in lines[1:end_idx]:
        m = re.match(r"^([A-Za-z0-9_-]+):[ \t]*(.*)$", line)
        if m:
            k, v = m.group(1), m.group(2).strip()
            if len(v) >= 2 and v[0] == v[-1] and v[0] in ('"', "'"):
                v = v[1:-1]
            data[k] = v
    return data, end_idx


def extract_section(lines, tag_name):
    open_re = re.compile(rf"^<{tag_name}>[ \t]*$", re.IGNORECASE)
    close_re = re.compile(rf"^</{tag_name}>[ \t]*$", re.IGNORECASE)
    inside = False
    buf = []
    for line in lines:
        if not inside:
            if open_re.match(line):
                inside = True
            continue
        if close_re.match(line):
            break
        buf.append(line)
    return buf


def parse_table_blocks(section_lines):
    tables = []
    cur = []
    for line in strip_fences_with_lines(section_lines):
        txt = line[1].strip()
        if txt.startswith("|") and txt.endswith("|"):
            cur.append(txt)
        else:
            if len(cur) >= 2:
                tables.append(cur)
            cur = []
    if len(cur) >= 2:
        tables.append(cur)
    return tables


def split_row(row):
    inner = row.strip()[1:-1]
    parts = [c.replace(r"\|", "|").strip() for c in re.split(r"(?<!\\)\|", inner)]
    return parts


def is_delim_row(cells):
    return all(bool(re.match(r"^:?-{2,}:?$", c)) for c in cells if c != "") and len(cells) > 0


def check_top_summary(lines, fm_end, label):
    errs = []
    out_lang_idx = None
    for i in range(fm_end + 1, len(lines)):
        if re.match(r"^<output_language>[ \t]*$", lines[i], re.IGNORECASE):
            out_lang_idx = i
            break
    if out_lang_idx is None:
        return [f"{label}: missing <output_language> tag (cannot locate top summary)"]
    header_slice = "\n".join(lines[fm_end + 1 : out_lang_idx])
    expected = [
        ("Purpose", r"^-[ \t]+\*\*Purpose\*\*:[ \t]+\S+"),
        ("Do not use when", r"^-[ \t]+\*\*Do not use when\*\*:[ \t]+\S+"),
        ("Input", r"^-[ \t]+\*\*Input\*\*:[ \t]+\S+"),
        ("Output", r"^-[ \t]+\*\*Output\*\*:[ \t]+\S+"),
    ]
    positions = []
    for key_label, pat in expected:
        m = re.search(pat, header_slice, re.MULTILINE)
        if not m:
            errs.append(f"{label}: missing top 4-line summary bullet '- **{key_label}**: ...' before <output_language>")
        else:
            positions.append(m.start())
    if len(positions) == 4 and positions != sorted(positions):
        errs.append(f"{label}: top 4-line summary bullets must appear in order ({', '.join(k for k, _ in expected)})")
    return errs


def analyze_workflow(wf_lines, label):
    errs = []
    tables = parse_table_blocks(wf_lines)
    step_numbers = []
    found_step_table = False
    yesno_count = 0
    found_yesno_table = False

    for tbl in tables:
        hdr = split_row(tbl[0])
        if len(tbl) < 3 or not is_delim_row(split_row(tbl[1])):
            continue
        hdr_join = " | ".join(h.lower() for h in hdr)
        # Check if this is the step table with Done when + Why not skip
        is_step_tbl = "done when" in hdr_join and "why not skip" in hdr_join
        if is_step_tbl and not found_step_table:
            found_step_table = True
            if len(hdr) < 4:
                errs.append(f"{label}: <workflow> step table must have at least 4 columns (Step, Action, Done when, Why not skip)")
                continue
            for r in tbl[2:]:
                cells = split_row(r)
                if len(cells) != len(hdr):
                    errs.append(f"{label}: <workflow> step row column count mismatch: {r}")
                    continue
                step_id = re.sub(r"[*` ]", "", cells[0])
                m_num = re.match(r"^(?:step|phase|단계)?([0-9]+)(?:단계)?$", step_id, re.IGNORECASE)
                if not m_num:
                    errs.append(f"{label}: <workflow> step table first column must be a step number, got '{cells[0]}'")
                    continue
                step_numbers.append(int(m_num.group(1)))
                for c_idx, cell in enumerate(cells[1:], start=2):
                    if not cell or cell == "-":
                        errs.append(f"{label}: <workflow> step {m_num.group(1)} has empty column {c_idx}")
            continue

        # Check if this is the Yes/No checklist table with violation rollback target
        is_yesno_tbl = "yes/no" in hdr_join and ("on violation" in hdr_join or "return to" in hdr_join)
        if is_yesno_tbl and not found_yesno_table:
            found_yesno_table = True
            if len(hdr) < 3:
                errs.append(f"{label}: <workflow> Yes/No checklist table must have 3 columns (#, Yes/No question, On violation -> return to)")
                continue
            rows = tbl[2:]
            yesno_count = len(rows)
            if yesno_count < 3 or yesno_count > 7:
                errs.append(f"{label}: <workflow> Yes/No checklist must have 3 to 7 items, got {yesno_count}")
            for r in rows:
                cells = split_row(r)
                if len(cells) < 3:
                    errs.append(f"{label}: malformed Yes/No checklist row: {r}")
                    continue
                q_cell, rb_cell = cells[1], cells[2]
                if "yes/no" not in q_cell.lower():
                    errs.append(f"{label}: checklist question must be binary '(Yes/No)': {q_cell}")
                if not re.search(r"[0-9]", rb_cell):
                    errs.append(f"{label}: checklist rollback target must name a step number, got '{rb_cell}'")

    if not found_step_table:
        errs.append(
            f"{label}: <workflow> must include a numbered step table with 'Done when' and 'Why not skip'"
        )
    elif len(step_numbers) < 3:
        errs.append(f"{label}: <workflow> must define at least 3 numbered steps, got {len(step_numbers)}")
    else:
        expected_seq = list(range(step_numbers[0], step_numbers[0] + len(step_numbers)))
        if step_numbers != expected_seq:
            errs.append(f"{label}: <workflow> step numbers must be contiguous {expected_seq}, got {step_numbers}")

    if not found_yesno_table:
        errs.append(
            f"{label}: <workflow> must include a 3-7 item binary checklist table with 'Yes/No' and 'On violation'"
        )

    wf_text = "\n".join(wf_lines)
    if not re.search(r"\bresume\b", wf_text, re.IGNORECASE):
        errs.append(f"{label}: <workflow> must specify a Resume procedure reading disk state first")

    return errs


def check_skill(skill_name):
    errs = []
    skill_dir = os.path.join(skills_root, skill_name)
    en_path = os.path.join(skill_dir, "SKILL.md")
    if not os.path.isfile(en_path):
        return [f"{skill_name}: missing SKILL.md"]

    en_text = open(en_path, encoding="utf-8").read()
    en_lines = en_text.splitlines()
    label = f"{skill_name}/SKILL.md"

    # Size ceiling
    if len(en_lines) > MAX_LINES:
        errs.append(f"{label}: {len(en_lines)} lines exceeds {MAX_LINES}-line ceiling (split overflow to references/)")
    if len(en_text) > MAX_EN_CHARS:
        est = len(en_text) // 4
        errs.append(f"{label}: ~{est} est. tokens ({len(en_text)} chars) exceeds {MAX_TOKENS}-token ceiling ({MAX_EN_CHARS} chars)")

    en_fm, en_fm_end = parse_frontmatter(en_lines)
    en_desc = en_fm.get("description", "")
    if len(en_desc) > MAX_DESC_CHARS:
        errs.append(f"{label}: description ({len(en_desc)} chars) exceeds {MAX_DESC_CHARS}-char budget")
    if "Use this skill when" not in en_desc:
        errs.append(f"{label}: description must include 'Use this skill when'")
    if not re.search(r"\b(Do not use|Not for)\b", en_desc):
        errs.append(f"{label}: description must state negative boundary ('Do not use...' or 'Not for...')")

    en_tags = [TAG_LINE_RE.match(l).group(1).lower() for _, l in strip_fences_with_lines(en_lines) if TAG_LINE_RE.match(l)]
    for sec in REQUIRED_SECTIONS:
        if f"<{sec}>" not in en_tags or f"</{sec}>" not in en_tags:
            errs.append(f"{label}: missing required section <{sec}>")

    errs.extend(check_top_summary(en_lines, en_fm_end, label))
    if "instructions/harness-engineering/references/skill-common-rules.md" not in en_text:
        errs.append(f"{label}: must reference `instructions/harness-engineering/references/skill-common-rules.md`")

    errs.extend(analyze_workflow(extract_section(en_lines, "workflow"), label))

    en_forb = "\n".join(extract_section(en_lines, "forbidden"))
    en_bg = len(re.findall(r"Bad[ \t]*`?:?[ \t]*.*->[ \t]*`?Good", en_forb, re.IGNORECASE))
    if en_bg < 3:
        errs.append(f"{label}: <forbidden> must include at least 3 'Bad: ... -> Good: ...' pairs (found {en_bg})")

    en_val_boxes = [l for _, l in strip_fences_with_lines(extract_section(en_lines, "validation")) if re.match(r"^[ \t]*-[ \t]+\[[ xX]\]", l)]
    if len(en_val_boxes) < 4:
        errs.append(f"{label}: <validation> must have at least 4 '- [ ]' checkboxes (found {len(en_val_boxes)})")

    # Walk all markdown files in skill_dir for (b) tool leaks and (c) link & sibling path validity
    instr_root = os.path.join(os.path.dirname(skills_root), "instructions")
    has_instr_root = os.path.isdir(instr_root)

    for dirpath, _, filenames in os.walk(skill_dir):
        for fn in sorted(filenames):
            if not fn.endswith(".md"):
                continue
            fpath = os.path.join(dirpath, fn)
            rel_skill = os.path.relpath(fpath, skill_dir).replace(os.sep, "/")
            rel_skills = f"{skill_name}/{rel_skill}"
            flines = open(fpath, encoding="utf-8").read().splitlines()

            # (b) Forbidden environment-specific tool names
            if not is_allowlisted_for_tool_leaks(rel_skills):
                for lno, raw_line in enumerate(flines, start=1):
                    for leak_label, leak_re in FORBIDDEN_TOOL_RES:
                        if leak_re.search(raw_line):
                            errs.append(f"{rel_skills}:{lno}: forbidden environment-specific reference ({leak_label})")

            # (c) Markdown links and relative cross-skill / instructions paths (outside code fences)
            for lno, line in strip_fences_with_lines(flines):
                for m in MD_LINK_RE.finditer(line):
                    href = m.group(1)
                    if re.match(r"^(https?://|mailto:|#)", href, re.IGNORECASE):
                        continue
                    clean = urllib.parse.unquote(href.split("#", 1)[0])
                    if not clean:
                        continue
                    target = os.path.normpath(os.path.join(os.path.dirname(fpath), clean))
                    rel_to_skill = os.path.relpath(target, skill_dir)
                    if rel_to_skill.startswith("..") or os.path.isabs(clean) or not os.path.exists(target):
                        errs.append(f"{rel_skills}:{lno}: unresolved or escaping markdown link '{href}'")

                for m in SIBLING_REF_RE.finditer(line):
                    sib = m.group(1)
                    sib_target = os.path.join(skills_root, sib, "SKILL.md")
                    if not os.path.isfile(sib_target):
                        errs.append(f"{rel_skills}:{lno}: sibling skill path '../{sib}/SKILL.md' does not exist")

                if has_instr_root:
                    for m in INSTR_REF_RE.finditer(line):
                        irel = m.group(1)
                        itarget = os.path.join(os.path.dirname(skills_root), irel)
                        if not os.path.isfile(itarget):
                            errs.append(f"{rel_skills}:{lno}: instruction path '{irel}' does not exist")

    return errs


all_dirs = sorted(
    d
    for d in os.listdir(skills_root)
    if not d.startswith(".")
    and not os.path.islink(os.path.join(skills_root, d))
    and os.path.isdir(os.path.join(skills_root, d))
)

if not all_dirs:
    print(f"skill harness: no skill directories found under {skills_root}", file=sys.stderr)
    sys.exit(1)

if selected:
    missing = [s for s in selected if s not in all_dirs]
    if missing:
        print(f"skill harness: unknown skill(s): {', '.join(missing)}", file=sys.stderr)
        sys.exit(2)
    targets = selected
else:
    targets = all_dirs

errors = []
for s in targets:
    errors.extend(check_skill(s))

if errors:
    for e in errors:
        print(f"FAIL {e}", file=sys.stderr)
    print(f"skill harness: failed ({len(errors)} error(s) across {len(targets)} skill(s))", file=sys.stderr)
    sys.exit(1)

print(f"skill harness: ok ({len(targets)} skill(s) passed all harness, portability, link, and budget gates)")
PY
