"""SiP. Tải tệp gốc vào bộ nhớ, đối chiếu giờ công và chỉ lưu kết quả tổng hợp."""
import hashlib
import io
import json
import locale
import platform
from pathlib import Path
from urllib.request import urlopen

import numpy as np
import pandas as pd
import sklearn
from sklearn.compose import ColumnTransformer
from sklearn.linear_model import Ridge
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from threadpoolctl import threadpool_limits

ROOT = Path(__file__).resolve().parent
COMMIT = "fed32c65e974bdcabd417c695508fed05f93c215"
REPO = "https://github.com/Derek-Jones/SiP_dataset"
BASE = f"https://raw.githubusercontent.com/Derek-Jones/SiP_dataset/{COMMIT}/"
DIGEST = {
    "Sip-task-info.csv": "28621aa8b0ce05c270085a78e96a4d37f1bb39c1a5d260059ff3c197de961a4a",
    "est-act-dates.csv": "4d5a5ea633969dd782ab3d6b2b0c6cf2fcc65d9bb1c22f332ac7d9abf5ead1e9",
    "LICENSE.md": "12058cb83e65ea2a3010c376b817cd95c027093fe2e01a7a790169b96e94745c",
}
ATTRIBUTION = ("SiP Task Effort Estimation, 2019, Dr Stephen Cullum / "
               "Software in Partnership Limited. Licensed under CC BY-NC-ND 4.0.")
DATES = ["EstimateOn", "StartedOn", "CompletedOn"]
CUTOFF = pd.Timestamp("2007-01-01")
SEED = 42
REPS = 10000


def get_bytes(filename):
    with urlopen(BASE + filename, timeout=45) as stream:
        raw = stream.read()
    if hashlib.sha256(raw).hexdigest() != DIGEST[filename]:
        raise ValueError(f"Nội dung khác phiên bản dùng trong phân tích: {filename}")
    return raw


def read_unique(filename, cols):
    d = pd.read_csv(io.BytesIO(get_bytes(filename)), encoding="latin-1",
                    usecols=["TaskNumber", *cols])
    if d.TaskNumber.isna().any() or d.groupby("TaskNumber")[cols].nunique(dropna=False).gt(1).any().any():
        raise ValueError("Cần rà soát khóa việc và các cột lặp trước khi gộp.")
    return len(d), d.drop_duplicates("TaskNumber")


def dataset():
    get_bytes("LICENSE.md")
    n, tasks = read_unique("Sip-task-info.csv",
        ["Category", "SubCategory", "ProjectCode", "StatusCode", "HoursEstimate", "HoursActual"])
    m, dates = read_unique("est-act-dates.csv", DATES)
    if set(tasks.TaskNumber) != set(dates.TaskNumber):
        raise ValueError("Hai tập có khóa việc khác nhau.")
    d = tasks.merge(dates, on="TaskNumber", validate="one_to_one")
    locale.setlocale(locale.LC_TIME, "C")
    for key in DATES:
        d[key] = pd.to_datetime(d[key], format="%d-%b-%y", errors="raise")
    closed = d[d.StatusCode.isin(["COMPLETED", "RELEASED", "FINISHED"])]
    valid = closed[closed.EstimateOn.le(closed.StartedOn) & closed.StartedOn.le(closed.CompletedOn)].copy()
    if valid.isna().any().any() or valid[["HoursEstimate","HoursActual"]].le(0).any().any():
        raise ValueError("Dữ liệu thiếu hoặc giờ không dương.")
    valid["log_est"] = np.log1p(valid.HoursEstimate)
    return valid, dict(rows_tasks=n, rows_dates=m, tasks=len(d), closed=len(closed),
                       complete_ordered=len(valid), same_day=int(valid.EstimateOn.eq(valid.StartedOn).sum()))


def predict(train, test, cols):
    numeric = [x for x in cols if x == "log_est"]
    categorical = [x for x in cols if x != "log_est"]
    enc = ColumnTransformer([
        ("numeric", StandardScaler(), numeric),
        ("categorical", OneHotEncoder(handle_unknown="ignore", sparse_output=False), categorical)
    ])
    x = enc.fit_transform(train[cols])
    model = Ridge(alpha=1, solver="svd").fit(x, np.log1p(train.HoursActual))
    return np.maximum(0, np.expm1(model.predict(enc.transform(test[cols]))))


def calculate(d, rule):
    train = d[d.CompletedOn.lt(CUTOFF)]
    test = d[d.EstimateOn.ge(CUTOFF)]
    assert train.CompletedOn.max() < test.EstimateOn.min()
    assert set(train.TaskNumber).isdisjoint(test.TaskNumber)
    designs = {
        "category": ["Category", "SubCategory"],
        "estimate": ["log_est"],
        "estimate_category": ["log_est", "Category", "SubCategory"],
        "estimate_category_project": ["log_est", "Category", "SubCategory", "ProjectCode"],
    }
    preds = {
        "median": np.full(len(test), train.HoursActual.median()),
        "raw_estimate": test.HoursEstimate.to_numpy(),
        **{name: predict(train, test, fields) for name, fields in designs.items()},
    }
    y = test.HoursActual.to_numpy()
    errs = {k: np.abs(v - y) for k, v in preds.items()}
    measures = [dict(rule=rule, model=k, mae_h=e.mean(), medae_h=np.median(e),
                     rmse_h=np.sqrt(np.mean(e**2))) for k, e in errs.items()]
    labels, projects = pd.factorize(test.ProjectCode, sort=True)
    n = len(projects)
    weights = np.random.default_rng(SEED).multinomial(n, np.repeat(1/n, n), size=REPS)
    sizes = np.bincount(labels)
    contrasts = []
    for base, new in [
            ("median", "estimate"),
            ("category", "estimate_category"),
            ("estimate", "estimate_category"),
            ("estimate_category", "estimate_category_project"),
            ("raw_estimate", "estimate")]:
        delta = errs[new] - errs[base]
        samples = (weights @ np.bincount(labels, weights=delta)) / (weights @ sizes)
        lo, hi = np.quantile(samples, [0.025, 0.975])
        contrasts.append(dict(rule=rule, base=base, new=new, delta_mae_h=delta.mean(),
                              ci025_h=lo, ci975_h=hi))
    return measures, contrasts, dict(eligible=len(d), train=len(train), test=len(test),
              crossing=len(d)-len(train)-len(test), projects_test=n,
              test_unseen_project=int((~test.ProjectCode.isin(train.ProjectCode)).sum()),
              max_project_share=float(sizes.max()/len(test)),
              test_start=str(test.EstimateOn.min().date()), test_end=str(test.EstimateOn.max().date()))


def main():
    valid, counts = dataset()
    meta = dict(citation=ATTRIBUTION, licence="https://creativecommons.org/licenses/by-nc-nd/4.0/",
                repository=REPO, revision=COMMIT, sha256=DIGEST, counts=counts,
                versions=dict(python=platform.python_version(), numpy=np.__version__,
                              pandas=pd.__version__, sklearn=sklearn.__version__),
                cutoff=str(CUTOFF.date()), bootstrap_project_reps=REPS, seed=SEED)
    scores, deltas = [], []
    for label, data in [("strict", valid[valid.EstimateOn.lt(valid.StartedOn)]),
                        ("same_day_allowed", valid)]:
        m, c, meta[label] = calculate(data, label)
        scores.extend(m)
        deltas.extend(c)
    for name, values in [("sai_so.csv", scores), ("doi_chieu.csv", deltas)]:
        pd.DataFrame(values).to_csv(ROOT / name, index=False, float_format="%.8f", lineterminator="\n")
    (ROOT / "thong_tin.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2)+"\n",
                                         encoding="utf8", newline="\n")
    print(ATTRIBUTION)
    print(json.dumps(counts))


if __name__ == "__main__":
    with threadpool_limits(limits=1):
        main()
