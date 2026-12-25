#!/usr/bin/env python3
"""Turns raw check results into the score report.

usage: report.py EXAM_DIR RESULTS_FILE [--missing nodeN] [--info "text"]...

RESULTS_FILE holds lines "node<TAB>C<TAB>task<TAB>PASS|FAIL<TAB>description<TAB>reason".
tasks.tsv in the exam directory holds "task<TAB>points<TAB>nodes<TAB>title".
"""
import sys

PASS_MARK = 70  # per cent


def main():
    exam_dir, results_file = sys.argv[1], sys.argv[2]
    missing, info = [], []
    args = sys.argv[3:]
    while args:
        a = args.pop(0)
        if a == "--missing":
            missing.append(args.pop(0))
        elif a == "--info":
            info.append(args.pop(0))

    tasks = []
    with open(exam_dir + "/tasks.tsv", encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            num, points, nodes, title = line.split("\t")
            tasks.append(dict(num=num, points=int(points), nodes=nodes.split(","), title=title, checks=[]))
    by_num = {t["num"]: t for t in tasks}

    with open(results_file, encoding="utf-8", errors="replace") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) < 5 or p[1] != "C" or p[2] not in by_num:
                continue
            by_num[p[2]]["checks"].append(dict(node=p[0], passed=p[3] == "PASS", desc=p[4],
                                               reason=p[5] if len(p) > 5 else ""))

    total = sum(t["points"] for t in tasks)
    earned = 0
    lines = []
    for t in tasks:
        ungraded = [n for n in t["nodes"] if n in missing]
        graded_nodes = {c["node"] for c in t["checks"]}
        not_run = [n for n in t["nodes"] if n not in graded_nodes and n not in missing]
        good = bool(t["checks"]) and all(c["passed"] for c in t["checks"]) and not ungraded and not not_run
        got = t["points"] if good else 0
        earned += got
        state = "PASS" if good else ("NOT GRADED" if ungraded and all(c["passed"] for c in t["checks"]) else "FAIL")
        lines.append("Task %2s  %-11s %-44s %3d/%-3d %s" % (t["num"], "+".join(t["nodes"]), t["title"][:44],
                                                           got, t["points"], state))
        if not good:
            for c in t["checks"]:
                mark = "ok  " if c["passed"] else "FAIL"
                extra = "" if c["passed"] or not c["reason"] else "  (" + c["reason"] + ")"
                lines.append("           [%s] %s: %s%s" % (mark, c["node"], c["desc"], extra))
            for n in ungraded:
                lines.append("           [ -- ] %s could not be reached, so its part was not checked" % n)
            for n in not_run:
                lines.append("           [ -- ] %s returned no result for this task" % n)

    pct = 100.0 * earned / total if total else 0.0
    need = -(-total * PASS_MARK // 100)
    print("\n".join(info))
    print()
    print("\n".join(lines))
    print()
    print("Score: %d / %d  (%.0f%%)   pass mark: %d (%d%%)   result: %s"
          % (earned, total, pct, need, PASS_MARK, "PASS" if earned >= need else "NOT YET"))
    if missing:
        print("Some checks did not run because %s could not be reached. Fix the connection between the" % ", ".join(missing))
        print("nodes, or log in to that node and run 'lab grade' there to see its part.")


if __name__ == "__main__":
    main()
