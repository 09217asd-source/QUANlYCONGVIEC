"""Đặc trưng phương pháp C tại thời điểm giao, chỉ dùng việc đã đóng."""
from math import isfinite
from statistics import mean, median
import pandas as pd

SKILLS = (0.5, 0.75, 1.0)


def timestamp(value):
    t = pd.Timestamp(value)
    if pd.isna(t):
        raise ValueError("Thiếu mốc thời gian")
    return t


def profile(job, person, assessment, history, k=10):
    """Trả None nếu chưa đạt điều kiện. history gồm các việc được giao thực tế."""
    if not isfinite(k) or k <= 0:
        raise ValueError("k phải dương và hữu hạn")
    when = timestamp(job["start"])
    required = job["min_skill"]
    if required not in SKILLS or isinstance(required, bool):
        raise ValueError("Ngưỡng chuyên môn ngoài thang mô hình")
    skill = assessment.get("skill")
    if (skill not in SKILLS or isinstance(skill, bool) or skill < required
            or not assessment.get("assessed_at")
            or timestamp(assessment["assessed_at"]) >= when
            or person.get("level") not in (1, 2, 3, 4) or isinstance(person.get("level"), bool)):
        return None

    mine, peers = [], []
    seen = set()
    for r in history:
        if r["kind"] != job["kind"] or r["job"] == job["job"]:
            continue
        if pd.isna(r.get("end")) or not timestamp(r["start"]) <= timestamp(r["end"]) < when:
            continue
        key = (r["person"], r["job"])
        if key in seen:
            raise ValueError("Trùng kết quả việc đã giao")
        seen.add(key)
        if r["person"] == person["person"]:
            mine.append(r)
        else:
            peers.append(r)

    same_level = [r for r in peers if r["level"] == person["level"]]
    exact = [r for r in same_level if r.get("skill") == skill]
    cohort = exact or same_level or peers
    source = ("kind_level_skill" if exact else "kind_level" if same_level
              else "kind" if peers else "default")
    info = dict(source=source, n=len(mine), peers=len(cohort), k=k)
    fields = dict(skill=float(skill), level=int(person["level"]), experience=len(mine))

    def blend(name, extract, aggregate, default):
        def values(rows):
            return [v for r in rows if (v := extract(r)) is not None]
        personal, group = values(mine), values(cohort)
        prior = aggregate(group) if group else default
        weight = len(personal) / (len(personal) + k)
        fields[name] = prior + weight * (aggregate(personal) - prior) if personal else prior
        info[name] = dict(weight=weight, n=len(personal), peers=len(group), prior=prior)

    def ratio(r):
        h, e = r.get("hours"), r.get("estimate")
        if pd.notna(h) and pd.notna(e) and isfinite(h) and isfinite(e) and h >= 0 and e > 0:
            return h / e

    def ontime(r):
        late = r.get("late")
        if pd.notna(late) and late in (0, 1):
            return 1 - late

    blend("ontime", ontime, mean, 0.5)
    blend("ratio", ratio, median, 1.0)
    return fields, info
