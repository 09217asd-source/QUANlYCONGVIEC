"""Làm sạch bản xuất đã thay thế định danh."""
from pathlib import Path
import json
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
COLS = "job person project block kind level phase complexity subtasks estimate start due end hours late skill".split()


def clean(frame, cfg):
    d = frame["job person project phase estimate start due end hours".split()].copy()
    stats = {"input": len(d)}

    def remove(reason, mask):
        stats[reason] = int(mask.sum())
        d.drop(index=d.index[mask], inplace=True)

    remove("missing_id", d[["job", "person", "project"]].isna().any(axis=1))
    remove("duplicate_job", d.job.duplicated(keep=False))
    for c in ("start", "end", "due"):
        d[c] = pd.to_datetime(d[c], format="mixed", errors="coerce")
    remove("missing_date", d[["start", "end", "due"]].isna().any(axis=1))
    remove("invalid_order", (d.end < d.start) | (d.due.dt.normalize() < d.start.dt.normalize()))
    for c in ("hours", "estimate"):
        d[c] = pd.to_numeric(d[c], errors="coerce")
    remove("missing_hours", d.hours.isna())
    remove("low_hours", d.hours <= max(0, cfg.get("min_hours", 0)))
    remove("high_hours", d.hours > cfg.get("max_hours", 300))
    remove("invalid_estimate", ~d.estimate.between(0, float("inf"), inclusive="neither"))
    # CT-4.9
    d["late"] = (d.end.dt.normalize() > d.due.dt.normalize()).astype(int)
    d["complexity"] = pd.cut(d.estimate, [0, 6, 12, 24, float("inf")], labels=False, right=False) + 1
    d["phase"] = d.phase.fillna("UNK")
    for c in ["block", "kind", "level", "skill"]:
        d[c] = "UNK"
    d["subtasks"] = float("nan")
    stats["output"] = len(d)
    return d[COLS].sort_values(["start", "job"]).reset_index(drop=True), stats


def main(cfg=None):
    source = ROOT / "du_lieu/tho/T.csv"
    data = pd.read_csv(source, dtype={c: str for c in ("job", "person", "project", "phase")})
    for c in ["job", "person", "project", "phase"]:
        if not data[c].dropna().str.fullmatch("[a-f0-9]{24}").all():
            raise ValueError("Chỉ chấp nhận tệp đã thay định danh theo quy ước G1")
    d, stats = clean(data, cfg or {})
    folder = ROOT / "du_lieu/sach"
    folder.mkdir(exist_ok=True, parents=True)
    d.to_csv(folder / "T.csv", index=False)
    (folder / "thong_ke_T.json").write_text(json.dumps(stats, indent=2), encoding="utf8")
    return d


if __name__ == "__main__":
    print(len(main()))
