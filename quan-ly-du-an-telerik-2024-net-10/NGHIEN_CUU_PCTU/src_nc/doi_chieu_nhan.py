"""EXP-13/14. Đối chiếu nhãn trên cùng mẫu kiểm định, không dùng tập kiểm thử."""
from __future__ import annotations

import argparse
from datetime import datetime
from hashlib import sha256
from importlib.metadata import version
from io import StringIO
from itertools import islice
import json
from pathlib import Path
import platform
import subprocess
from time import perf_counter

import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.impute import SimpleImputer
from sklearn.linear_model import LogisticRegression, Ridge
from sklearn.metrics import average_precision_score, brier_score_loss, mean_absolute_error, mean_squared_error
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from threadpoolctl import threadpool_limits

from ._fit import CAT, NUM, features, summarize

ROOT = Path(__file__).resolve().parents[1]
WEEKS = (12, 18, 24, 30, 36)
SEEDS = tuple(range(42, 47))
DAY = pd.Timedelta(days=1)


def source(variant):
    """Chỉ đọc tiêu đề và 44 × 24 dòng đầu của tệp giao việc mô phỏng."""
    path = ROOT / 'du_lieu' / 'tap_S' / f'{variant}.csv'
    with path.open(encoding='utf8') as handle:
        content = ''.join(islice(handle, 1 + 44 * 24))
    data = pd.read_csv(StringIO(content), parse_dates=['start', 'end', 'due', 'last_end'])
    origin = pd.Timestamp('2025-01-06')
    assert np.array_equal(data.batch, np.repeat(np.arange(1, 45), 24))
    assert data.start.eq(origin + pd.to_timedelta((data.batch - 1) * 7, unit='D')).all()
    assert data.split.eq(np.where(data.batch <= 36, 'train', 'val')).all()
    assert data.job.is_unique and data.eligible.eq(1).all()
    assert (data.last_end.isna() | (data.last_end < data.start)).all()
    assert data.estimate.gt(0).all() and data.hours.gt(0).all()
    assert data.late.eq(data.end > data.due).all()
    assert data.late.eq(np.ceil((data.hours + data.load) / 8) > data.days).all()
    assert not set(CAT + NUM).intersection({'hours', 'late', 'end', 'last_end'})
    return data, origin, dict(csv=path.relative_to(ROOT).as_posix(), generator='src_nc/tap_S.py',
                              seed=42, lines=1 + len(data), sha256_utf8_lf=sha256(content.encode()).hexdigest())


def inputs(train, val):
    # Sao chép cấu hình _fit.prepare để không cần truyền tập kiểm thử.
    encoder = ColumnTransformer([
        ('cat', OneHotEncoder(handle_unknown='ignore', max_categories=24, sparse_output=False), CAT),
        ('num', make_pipeline(SimpleImputer(strategy='median', keep_empty_features=True), StandardScaler()), NUM)])
    encoder.fit(features(train))
    return encoder.transform(features(train)), encoder.transform(features(val))


def label(frame, method):
    if method == 'late_direct':
        return (frame.end > frame.due).astype(int)
    if method == 'late_grace':
        return (frame.end > frame.due + DAY).astype(int)
    if method == 'late_over':
        return (frame.hours > frame.estimate).astype(int)
    if method == 'late_ontime':
        return (frame.end <= frame.due).astype(int)
    raise ValueError(method)


def hour_metrics(frame, prediction):
    return dict(mae=float(mean_absolute_error(frame.hours, prediction)),
                rmse=float(np.sqrt(mean_squared_error(frame.hours, prediction))))


def late_metrics(frame, probability):
    return dict(brier=float(brier_score_loss(frame.late, probability)),
                ap=float(average_precision_score(frame.late, probability)))


def differences(frame, method):
    y = label(frame, method)
    actual = frame.late
    proxy = 1-y if method == 'late_ontime' else y
    return dict(positives=int(proxy.sum()), fp=int(((proxy == 1) & (actual == 0)).sum()),
                fn=int(((proxy == 0) & (actual == 1)).sum()), mismatch=float((proxy != actual).mean()))


def compare(train, val, x, v, seed, weeks):
    predictions = val[['job', 'hours', 'late', 'estimate']].copy()
    predictions.insert(0, 'weeks', weeks)
    predictions.insert(0, 'seed', seed)
    scores, curve = {}, []
    full = weeks == WEEKS[-1]
    target = {'hours_direct': (train.hours, lambda u: u)}
    if full:
        scores['estimate'] = hour_metrics(val, val.estimate)
        target.update(hours_residual=(train.hours - train.estimate, lambda u: u + val.estimate),
                      hours_ratio=(train.hours / train.estimate, lambda u: u * val.estimate),
                      hours_log=(np.log1p(train.hours), np.expm1))
    for method, (y, inverse) in target.items():
        ridge = Ridge(alpha=1.).fit(x, y)
        predictions[method] = np.maximum(0, inverse(ridge.predict(v)))
        scores[method] = hour_metrics(val, predictions[method])
        if method == 'hours_direct':
            h_train = hour_metrics(train, np.maximum(0, ridge.predict(x)))

    events = ['late_direct', 'late_grace', 'late_over', 'late_ontime'] if full else ['late_direct']
    for method in events:
        clf = LogisticRegression(C=1., max_iter=1500, random_state=seed).fit(x, label(train, method))
        assert int(clf.n_iter_.max()) < 1500
        p = clf.predict_proba(v)[:, 1]
        predictions[method] = 1-p if method == 'late_ontime' else p
        scores[method] = {**late_metrics(val, predictions[method]), **differences(val, method)}
        if method == 'late_direct':
            l_train = late_metrics(train, clf.predict_proba(x)[:, 1])

    curve.append(dict(seed=seed, weeks=weeks, split='train', n=len(train), **h_train, **l_train))
    curve.append(dict(seed=seed, weeks=weeks, split='val', n=len(val), **scores['hours_direct'],
                      **late_metrics(val, predictions.late_direct)))
    return predictions, curve, scores


def write_json(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2, allow_nan=False) + '\n', encoding='utf8')


def run(variant, exp, out, revision):
    begin = perf_counter()
    data, origin, info = source(variant)
    val = data.loc[(data.batch > 36) & (data.end < origin + 44 * 7 * DAY)].copy()
    cfg = dict(variant=variant, experiment=exp, source=info, seeds=SEEDS, weeks=WEEKS,
               validation_weeks=[37, 44], test_used=False, train_end_rule='end < start of next week',
               validation_end_rule='end < start of week 45', categorical=CAT, numeric=NUM,
               encoder='src_nc._fit semantics, fit on train only', threads=1, ridge_alpha=1.,
               logistic_C=1., logistic_max_iter=1500, calibrated=False, metrics_on_original_targets=True)
    frames, curves, table, results, sizes = [], [], [], {}, {}
    for weeks in WEEKS:
        train = data.loc[(data.batch <= weeks) & (data.end < origin + weeks * 7 * DAY)].copy()
        assert train.end.max() < val.start.min()
        x, v = inputs(train, val)
        sizes[str(weeks)] = dict(train=len(train), val=len(val), excluded_train=weeks*24-len(train),
                                 excluded_val=8*24-len(val), late_train=int(train.late.sum()),
                                 late_val=int(val.late.sum()))
        for seed in SEEDS:
            predictions, curve, scores = compare(train, val, x, v, seed, weeks)
            frames.append(predictions)
            curves.extend(curve)
            if weeks == WEEKS[-1]:
                results[seed] = scores
                for name, scores_row in scores.items():
                    task = 'late' if name.startswith('late_') else 'hours'
                    table.append(dict(seed=seed, target=task, method=name, **scores_row))
    elapsed = perf_counter() - begin
    versions = {k: version(k) for k in ('numpy','scipy','pandas','scikit-learn','threadpoolctl')}
    versions['python'] = platform.python_version()
    out.mkdir(parents=True, exist_ok=False)
    write_json(out / 'cau_hinh.json', cfg)
    write_json(out / 'chi_so.json', dict(**summarize(results), seconds=elapsed, commit=revision,
               sizes=sizes, versions=versions, seeds=SEEDS, variant=variant, experiment=exp, test_used=False))
    pd.concat(frames, ignore_index=True).to_csv(out / 'du_doan.csv', index=False)
    pd.DataFrame(curves).to_csv(out / 'duong_hoc.csv', index=False)
    pd.DataFrame(table).to_csv(out / 'so_sanh.csv', index=False)
    (out / 'nhat_ky.txt').write_text(
        f'{datetime.now():%F %T} TRAIN_VAL_ONLY {exp} {variant} {revision} {elapsed:.3f}s\n'
        'py -3.11 -m src_nc.doi_chieu_nhan --out _replay_nhan\n', encoding='utf8')
    print(exp, variant, sizes['36'], f'{elapsed:.3f}s')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, default=Path('thuc_nghiem'))
    args = parser.parse_args()
    rev = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
    targets = {'S1': 'EXP-13', 'S2': 'EXP-14'}
    if any((args.out / exp).exists() for exp in targets.values()):
        parser.error('Thư mục EXP đã có. Dùng --out kèm đường dẫn mới để tái lập.')
    with threadpool_limits(limits=1):
        for variant, exp in targets.items():
            run(variant, exp, args.out / exp, rev)


if __name__ == '__main__':
    main()
