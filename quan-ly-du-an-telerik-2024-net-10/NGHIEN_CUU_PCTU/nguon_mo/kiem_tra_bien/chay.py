"""So sánh có cặp từng nhóm đầu vào của EXP-13/14, chỉ dùng 44 tuần đầu."""
from pathlib import Path
import sys
import json
import hashlib
import platform
import subprocess
import itertools
from datetime import datetime
from importlib.metadata import version
from time import perf_counter
from argparse import ArgumentParser

import pandas as pd
import numpy as np
from sklearn.linear_model import Ridge, LogisticRegression
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.impute import SimpleImputer
from sklearn.pipeline import make_pipeline
from threadpoolctl import threadpool_limits

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
from src_nc._fit import CAT, NUM, features
from src_nc.doi_chieu_nhan import source, inputs, SEEDS, DAY, write_json

GROUPS = {
    "context": ["block", "kind", "phase"],
    "scope": ["complexity", "subtasks"],
    "estimate": ["estimate"],
    "days": ["days"],
    "profile": ["level", "skill"],
    "history": ["experience", "ontime", "ratio"],
    "workload": ["backlog", "load"],
}
assert sorted(itertools.chain.from_iterable(GROUPS.values())) == sorted(CAT + NUM)
B = 1000
VARIANTS = {"S1": "EXP-13", "S2": "EXP-14"}
METRICS = ("mae", "brier")
# Two-sided sign-flip sensitivity analysis, all 256 assignments to eight weeks.
SIGNS = np.asarray(list(itertools.product((-1, 1), repeat=8)))
DRAWS = np.random.default_rng(42).integers(0, 8, (B, 8))


def encode(train, val, omit):
    cat = [k for k in CAT if k not in omit]
    num = [k for k in NUM if k not in omit]
    enc = ColumnTransformer([
        ("cat", OneHotEncoder(handle_unknown="ignore", max_categories=24, sparse_output=False), cat),
        ("num", make_pipeline(SimpleImputer(strategy="median", keep_empty_features=True), StandardScaler()), num),
    ])
    enc.fit(features(train))
    return enc.transform(features(train)), enc.transform(features(val))


def predict(train, val, omit, seed):
    x, v = encode(train, val, omit)
    if not omit:
        for a, b in zip((x, v), inputs(train, val)):
            np.testing.assert_array_equal(a, b)
    hours = Ridge(alpha=1.).fit(x, train.hours)
    late = LogisticRegression(C=1., max_iter=1500, random_state=seed).fit(x, train.late)
    assert late.n_iter_.max() < 1500
    return np.maximum(0, hours.predict(v)), late.predict_proba(v)[:, 1]


def paired(weekly, ref, test):
    diff = weekly - ref
    assert diff.shape == (8,)
    lo, hi = np.quantile(diff[DRAWS].mean(axis=1), [.025, .975])
    p = np.mean(np.abs(SIGNS @ diff) >= abs(diff.sum()) - 1e-12) if test else None
    return dict(value=weekly.mean(), delta=diff.mean(), low95=lo, high95=hi,
                worse_weeks=int((diff > 0).sum()), p_flip=p)


def evaluate(s, exp, preds, table, weekly, summaries):
    data, origin, info = source(s)
    original = ROOT / "thuc_nghiem" / exp
    cfg = json.loads((original / "cau_hinh.json").read_text("utf8"))
    assert info == cfg["source"] and cfg["test_used"] is False
    assert cfg["categorical"] == CAT and cfg["numeric"] == NUM
    assert cfg["seeds"] == list(SEEDS) and cfg["validation_weeks"] == [37, 44]
    assert cfg["ridge_alpha"] == cfg["logistic_C"] == 1 and cfg["logistic_max_iter"] == 1500
    train = data.loc[(data.batch <= 36) & (data.end < origin + 36 * 7 * DAY)].copy()
    val = data.loc[(data.batch > 36) & (data.end < origin + 44 * 7 * DAY)].copy()
    assert train.end.max() < val.start.min() and not data.split.eq("test").any()
    assert (train.start < train.due).all() and (val.start < val.due).all()
    assert np.array_equal(val.batch, np.repeat(np.arange(37, 45), 24))
    ref_pred = pd.read_csv(original / "du_doan.csv").query("weeks == 36")
    ref = json.loads((original / "chi_so.json").read_text("utf8"))
    assert ref["sizes"]["36"]["train"] == len(train)
    assert ref["sizes"]["36"]["val"] == len(val)
    summaries[s] = dict(source=info, reference=exp, train=len(train), val=len(val),
                        train_late=int(train.late.sum()), val_late=int(val.late.sum()),
                        test_used=False, max_abs_error=0.)
    truth = np.array([val.hours, val.late])
    prev = np.full(len(val), train.late.mean())
    baseline = {
        "constant": (np.full(len(val), train.hours.median()), prev),
        "rule": (val.estimate.values, ((val.estimate + val.load) > 8 * val.days).astype(float).values),
    }
    methods = {"full": [], **{"drop_" + k: v for k, v in GROUPS.items()},
               **{"single_" + f: [f] for f in CAT + NUM if [f] not in GROUPS.values()},
               **{k: [] for k in baseline}}
    for method, omit in methods.items():
        family = "group" if method.startswith("drop_") else "single" if method.startswith("single_") else ""
        all_seeds = []
        for seed in SEEDS:
            pred = np.array(baseline[method] if method in baseline else predict(train, val, omit, seed))
            assert np.isfinite(pred).all() and (pred >= 0).all() and (pred[1] <= 1).all()
            if method == "full":
                check = ref_pred.loc[ref_pred.seed.eq(seed)]
                np.testing.assert_array_equal(check.job, val.job)
                expected = check[["hours_direct", "late_direct"]].to_numpy().T
                summaries[s]["max_abs_error"] = max(summaries[s]["max_abs_error"],
                                                   float(np.max(np.abs(pred - expected))))
                np.testing.assert_allclose(pred, expected, atol=1e-11, rtol=0)
            all_seeds.append(pred)
        # With the original deterministic solvers repeated seeds coincide.
        predictions = np.array(all_seeds)
        np.testing.assert_allclose(predictions, np.broadcast_to(predictions[0], predictions.shape),
                                   atol=1e-12, rtol=0)
        preds.append(pd.DataFrame(dict(variant=s, job=val.job, batch=val.batch,
                                       method=method, hours_hat=predictions[0, 0], prob=predictions[0, 1])))
        losses = np.abs(predictions - truth)
        losses[:, 1] **= 2
        by_seed = losses.mean(axis=2)
        by_week = losses.mean(axis=0).reshape(2, 8, 24).mean(axis=2)
        if method == "full":
            ref_week = by_week.copy()
            for i, target in enumerate(("hours_direct", "late_direct")):
                np.testing.assert_allclose(by_seed[:, i], ref["metrics"][target][METRICS[i]]["mean"],
                                           atol=1e-11, rtol=0)
        for i, metric in enumerate(METRICS):
            row = paired(by_week[i], ref_week[i], bool(family))
            table.append(dict(variant=s, method=method, removed="|".join(omit), metric=metric,
                              seed_sd=by_seed[:, i].std(ddof=1), **row, family=family))
            weekly.extend(dict(variant=s, method=method, metric=metric, week=37+j, value=v,
                               delta=v-ref_week[i,j]) for j, v in enumerate(by_week[i]))


def holm(table):
    for family in ["group", "single"]:
        order = sorted([r for r in table if r["family"] == family], key=lambda r: r["p_flip"])
        h = 0
        for i, r in enumerate(order):
            h = max(h, min(1., (len(order) - i) * r["p_flip"]))
            r["p_holm"] = h


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=HERE/"ket_qua")
    out = parser.parse_args().out
    if out.exists():
        parser.error("Dùng --out với một thư mục mới để bảo toàn lần chạy trước.")
    begin = perf_counter()
    preds, table, weekly, summaries = [], [], [], {}
    with threadpool_limits(limits=1):
        for s, exp in VARIANTS.items():
            evaluate(s, exp, preds, table, weekly, summaries)
    holm(table)
    try:
        rev = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True,
                                      stderr=subprocess.DEVNULL).strip()
    except (FileNotFoundError, subprocess.CalledProcessError):
        rev = None
    files = [Path(__file__), ROOT/"src_nc"/"_fit.py", ROOT/"src_nc"/"doi_chieu_nhan.py"]
    hashes = {f.relative_to(ROOT).as_posix(): hashlib.sha256(f.read_bytes()).hexdigest() for f in files}
    versions = {k:version(k) for k in ["numpy","scipy","pandas","scikit-learn","threadpoolctl"]}
    versions["python"] = platform.python_version()
    out.mkdir(parents=True, exist_ok=False)
    write_json(out/"cau_hinh.json", dict(groups=GROUPS, categorical=CAT, numeric=NUM, seeds=SEEDS,
               ridge_alpha=1., logistic_C=1., max_iter=1500, calibrated=False, threads=1,
               train_weeks=[1,36], validation_weeks=[37,44], cutoff="end before next split",
               bootstrap_unit="week", bootstrap_seed=42, replicates=B, test_used=False,
               hash_sha256=hashes, methods="full, drop_group, single_column, constant, rule"))
    write_json(out/"chi_so.json", dict(samples=summaries, seconds=perf_counter()-begin,
               git_reference=rev, versions=versions, seeds=SEEDS, test_used=False))
    pd.concat(preds).to_csv(out/"du_doan.csv",index=False)
    pd.DataFrame(weekly).to_csv(out/"tuan.csv",index=False)
    result = pd.DataFrame(table)
    result.to_csv(out/"so_sanh.csv",index=False)
    (out/"nhat_ky.txt").write_text(
        f"{datetime.now():%Y-%m-%d %H:%M:%S} TRAIN_VAL_ONLY S1 S2, weeks 1-44. EXP-13/14 matched.\n"
        "py -3.11 -B nguon_mo/kiem_tra_bien/chay.py --out nguon_mo/kiem_tra_bien/lap_lai\n",encoding="utf8")
    print(summaries)
    print(result.loc[~result.method.str.startswith("single_"),
          ["variant","method","metric","value","delta","low95","high95","p_holm"]].to_string(index=False))


if __name__ == "__main__":
    main()
