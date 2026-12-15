#!/usr/bin/env bash
# Regression protection for canonical hyper-seo SKILL.md structure and links.
# The package validator checks support links; the harness enforces required tags.
set -uo pipefail
# shellcheck disable=SC1090,SC1091  # path depends on the caller and the runner
source "${HYPERCORE_TEST_LIB:-$(dirname "$0")/../lib/test-lib.sh}"
test_init

ROOT=${HYPERCORE_ROOT:-$(CDPATH='' cd -- "$(dirname "$0")/../.." && pwd)}
VALIDATOR="$ROOT/scripts/validate-skill.sh"
HARNESS="$ROOT/scripts/check-skill-harness.sh"
SKILL="$ROOT/skills/hyper-seo"

# structural_tags <file> — whole-line structural tags, lowercased.
structural_tags() {
  awk '
    tolower($0) ~ /^<\/?[a-z][a-z0-9_]*>[ \t]*$/ {
      line = tolower($0)
      sub(/[ \t\r]+$/, "", line)
      print line
    }
  ' "$1"
}

# validate_skill <target> <out-json> — run the validator, print its exit code.
validate_skill() {
  local target=$1 out=$2 rc=0
  bash "$VALIDATOR" "$target" --json >"$out" 2>/dev/null || rc=$?
  printf '%s\n' "$rc"
}

case_canonical_structure() {
  local work rc
  work=$(new_workdir)
  rc=$(validate_skill "$SKILL" "$work/report.json")
  assert_json_eq "$work/report.json" '.ok' "true" "validator ok"
  assert_json_eq "$work/report.json" '.failures | length' "0" "validator failures"
  assert_eq "0" "$rc" "validator exit"

  structural_tags "$SKILL/SKILL.md" >"$work/core.tags"
  assert_file_contains "$work/core.tags" '<scoring>' "SEO scoring section"
  assert_success bash "$HARNESS" --root "$ROOT/skills" --skill hyper-seo
}

case_required_tag_missing() {
  local work copy target out
  work=$(new_workdir)
  mkdir -p "$work/skills"
  cp -R "$SKILL" "$work/skills/hyper-seo"
  copy="$work/skills/hyper-seo"
  target="$copy/SKILL.md"
  awk 'tolower($0) !~ /^<\/?validation>[ \t]*$/' "$target" >"$work/skill.md"
  mv "$work/skill.md" "$target"
  out=$(bash "$HARNESS" --root "$work/skills" --skill hyper-seo 2>&1) && fail "missing core tag must fail"
  assert_contains "$out" 'missing required section <validation>' "validation tag diagnostic"
}

case_missing_support_link() {
  local work copy rc
  work=$(new_workdir)
  copy="$work/hyper-seo"
  cp -R "$SKILL" "$copy"
  printf '\n- [Extra rule](rules/missing-rule.md)\n' >>"$copy/SKILL.md"
  rc=$(validate_skill "$copy" "$work/report.json")
  assert_eq "1" "$rc" "validator exit for missing rule"
  assert_json_eq "$work/report.json" '.failures[] | select(.code == "SUPPORT_LINK_MISSING") | .href' 'rules/missing-rule.md' "missing rule path"
}

run_case "hyper-seo canonical SKILL.md has valid harness and scoring sections" case_canonical_structure
run_case "removing a required canonical tag identifies the missing section" case_required_tag_missing
run_case "an unresolved Markdown rule link identifies the missing file" case_missing_support_link
test_summary
