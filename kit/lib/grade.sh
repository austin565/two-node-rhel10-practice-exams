# shellcheck shell=bash
# Grading framework. An exam's grade-nodeN.sh file is a list of:
#
#     task 7
#     ok "text the student sees" helper arg...
#
# Each `ok` line is one check. A task earns its points only when every check of that task
# passes on both nodes. Results go to file descriptor 3, one tab-separated line per check:
#     C <task> <PASS|FAIL> <description> <reason>

_task=0
task() { _task=$1; }

ok() {
  local desc=$1 rc=0 pid wd reason
  shift
  : >"$LAB_WHY"
  # (file descriptor 3 is closed for everything started here, so that a process left behind
  #  by a check cannot keep the result stream open)
  ( "$@" ) 3>&- >>"$LAB_DEBUG" 2>&1 </dev/null &
  pid=$!
  ( sleep "${LAB_CHECK_TIMEOUT:-60}"; kill -TERM "$pid" 2>/dev/null ) 3>&- >/dev/null 2>&1 </dev/null &
  wd=$!
  wait "$pid" 2>/dev/null || rc=$?
  pkill -P "$wd" 2>/dev/null
  kill "$wd" 2>/dev/null
  wait "$wd" 2>/dev/null
  if (( rc == 0 )); then
    printf 'C\t%s\tPASS\t%s\t\n' "$_task" "$desc" >&3
  else
    reason=$(head -n 1 "$LAB_WHY" 2>/dev/null | tr '\t' ' ')
    (( rc == 143 )) && reason="the check did not finish in time"
    printf 'C\t%s\tFAIL\t%s\t%s\n' "$_task" "$desc" "$reason" >&3
  fi
  printf '[task %s] %s -> rc=%s %s\n' "$_task" "$desc" "$rc" "${reason:-}" >>"$LAB_DEBUG"
  return 0
}

# grade_local EXAM  -> prints the result lines for this node on stdout
grade_local() {
  local exam=$1 role file
  role=$(lab_role)
  file="$(exam_dir "$exam")/grade-$role.sh"
  [[ -f $file ]] || die "exam $exam has no grader for $role"
  LAB_WHY=$(mktemp /tmp/labwhy.XXXXXX)
  LAB_DEBUG=$LAB_STATE/grade-debug.log
  export LAB_WHY LAB_DEBUG
  : >"$LAB_DEBUG"
  exec 3>&1
  # shellcheck disable=SC1090
  # Checks are plain shell: a pipeline counts as passed when its last command succeeds, and an
  # unset variable is empty. (The lab command itself runs with stricter settings.)
  ( set +eu; set +o pipefail; source "$file" ) 2>>"$LAB_DEBUG"
  exec 3>&-
  rm -f "$LAB_WHY"
}
