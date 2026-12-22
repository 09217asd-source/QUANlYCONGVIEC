"""Tính lại số liệu từ các dự báo, kiểm tra lần lặp và vẽ biểu đồ bằng tệp đã kiểm."""
from pathlib import Path
from argparse import ArgumentParser
import json
from io import StringIO
import itertools
import hashlib
import math

import numpy as np
import pandas as pd
from scipy.stats import rankdata
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LABELS = {
    "estimate":"Dự toán giờ",
    "scope":"Độ khó và số việc con",
    "profile":"Cấp bậc và chuyên môn",
    "history":"Lịch sử cá nhân",
    "days":"Số ngày đến hạn",
    "workload":"Việc tồn và tải giờ",
    "context":"Khối, loại việc và giai đoạn",
}


def check_metrics(path):
    cfg = json.loads((path/"cau_hinh.json").read_text(encoding="utf-8"))
    samples = json.loads((path/"chi_so.json").read_text(encoding="utf-8"))["samples"]
    scores = pd.read_csv(path/"so_sanh.csv", keep_default_na=False)
    weekly = pd.read_csv(path/"tuan.csv")
    pred = pd.read_csv(path/"du_doan.csv")
    counts = [len(scores),len(weekly),len(pred)]
    assert counts == [88,704,8448]
    assert not pred.duplicated(["variant","job","method"]).any()
    assert not scores.duplicated(["variant","metric","method"]).any()
    assert not weekly.duplicated(["variant","metric","method","week"]).any()
    assert set(weekly.week) == set(range(37,45))
    assert set(scores.variant) == {"S1", "S2"} and set(scores.metric) == {"mae", "brier"}
    bounds = np.random.default_rng(42).integers(0,8,size=(1000,8))
    for dataset, entry in samples.items():
        with (ROOT/entry["source"]["csv"]).open(encoding="utf8") as f:
            content = "".join(itertools.islice(f,1057))
        assert hashlib.sha256(content.encode()).hexdigest() == entry["source"]["sha256_utf8_lf"]
        df = pd.read_csv(StringIO(content),parse_dates=["start","end"])
        cut = df[df.batch == 37].start.min()
        train = df[(df.split == "train") & (df.end < cut)]
        valid = df[(df.split == "val") & (df.end < cut+pd.Timedelta(weeks=8))]
        assert len(train) == entry["train"] and len(valid) == entry["val"] == 192
        assert set(valid.batch) == set(range(37,45))
        given = pred.loc[pred.variant == dataset]
        assert set(valid.job) == set(given.job)
        merged = given.merge(valid[["job","batch","hours","late","estimate","load","days"]],
                             on=["job","batch"],validate="many_to_one")
        assert len(merged) == 192*22
        constant = merged[merged.method == "constant"]
        rule = merged[merged.method == "rule"]
        np.testing.assert_allclose(constant.hours_hat,train.hours.median())
        np.testing.assert_allclose(constant.prob,train.late.mean())
        np.testing.assert_allclose(rule.hours_hat,rule.estimate)
        np.testing.assert_allclose(rule.prob,((rule.estimate+rule.load)/8 > rule.days).astype(int))
        base = pd.read_csv(ROOT/"thuc_nghiem"/entry["reference"]/"du_doan.csv")
        match = merged[merged.method=="full"].merge(base[base.weeks==36],on="job",validate="one_to_many")
        assert len(match)==192*5
        np.testing.assert_allclose(match.hours_hat,match.hours_direct,rtol=0,atol=1e-11)
        np.testing.assert_allclose(match.prob,match.late_direct,rtol=0,atol=1e-11)
        for target, z in (("mae",(merged.hours_hat-merged.hours).abs()), ("brier",(merged.prob-merged.late)**2)):
            losses = z.groupby([merged.method,merged.batch]).mean().unstack()
            for rec in scores[(scores.variant==dataset)&(scores.metric==target)].itertuples():
                wk = weekly[(weekly.variant==dataset)&(weekly.metric==target)&(weekly.method==rec.method)].sort_values("week")
                v = losses.loc[rec.method]
                delta = v-losses.loc["full"]
                np.testing.assert_allclose(wk.value,v,atol=1e-11,rtol=0)
                np.testing.assert_allclose(wk.delta,delta,atol=1e-11,rtol=0)
                assert rec.worse_weeks == (delta > 0).sum()
                ci = np.percentile(delta.to_numpy()[bounds].mean(axis=1), [2.5,97.5])
                np.testing.assert_allclose([rec.low95,rec.high95,rec.value,rec.delta], [*ci,v.mean(),delta.mean()], atol=1e-11,rtol=0)
                if rec.family:
                    p = sum(abs(np.dot(q,delta))>=abs(delta.sum())-1e-12 for q in itertools.product([-1,1],repeat=8))/256
                    assert math.isclose(float(rec.p_flip),p,abs_tol=1e-10)
    for tag,n in [("group",28),("single",48)]:
        fam = scores[scores.family == tag].sort_values("p_flip")
        assert len(fam)==n
        raw = fam.p_flip.astype(float).to_numpy()
        order = np.argsort(raw)
        holm = np.minimum(1,np.maximum.accumulate(raw[order]*np.arange(n,0,-1)))
        np.testing.assert_allclose(fam.p_holm.astype(float).to_numpy()[order],holm,atol=1e-12)
    return scores, counts


def draw(scores):
    plt.rcParams.update({"font.family":"DejaVu Sans", "font.size":11, "axes.titleweight":"bold"})
    fig, axs = plt.subplots(1,2,figsize=(11.6,5.0),layout=None)
    fig.subplots_adjust(left=.24,right=.99,top=.83,bottom=.11,wspace=.09)
    for ax, metric, title in zip(axs,["mae","brier"],["Thay đổi MAE (giờ)", "Thay đổi điểm Brier"]):
        for i in range(0,7,2):
            ax.axhspan(i-.5,i+.5,color="#f1f5f8",zorder=0)
        ax.axvline(0,linestyle="--",lw=1,color="#42536a",zorder=2)
        for ds, c, off, marker in [("S1","#006685",-.14,"o"),("S2","#c34418",.14,"D")]:
            rows = scores[(scores.variant==ds)&(scores.metric==metric)].set_index("method")
            sub = rows.loc[["drop_"+k for k in LABELS]]
            ax.errorbar(sub.delta,np.arange(len(sub))+off,xerr=[sub.delta-sub.low95,sub.high95-sub.delta],
                        color=c,fmt=marker,lw=1.9,capsize=3,ms=6,zorder=3,label=ds)
        ax.set_title(title,pad=10,color="#213c52")
        ax.set_ylim(6.5,-.5)
        ax.set_yticks(np.arange(len(LABELS)),list(LABELS.values()) if metric=="mae" else [""]*len(LABELS))
        ax.spines[:].set_visible(False)
        ax.tick_params(axis="both",length=0,pad=7,labelcolor="#213c52")
        ax.grid(axis="x",alpha=.2,zorder=1)
        ax.set_xticks([-.2,0,.4,.8,1.2] if metric=="mae" else [0,.03,.06,.09,.12])
        ax.xaxis.set_major_formatter(FuncFormatter(lambda x,pos: f"{x:g}".replace(".",",")))
    fig.text(.24,.943,"Bỏ nhóm biến nào làm sai số tăng?",size=15,weight="bold",color="#183c50")
    fig.legend(*axs[1].get_legend_handles_labels(),loc="upper right",bbox_to_anchor=(.99,1.01),frameon=False,ncol=2)
    fig.savefig(HERE/"anh_huong_nhom_bien.png",dpi=300,bbox_inches="tight",pad_inches=.1)
    plt.close(fig)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--lap",type=Path,help="Đường dẫn tới lần lặp độc lập")
    parser.add_argument("--ve",action="store_true")
    args = parser.parse_args()
    root = HERE/"ket_qua"
    scores, counts = check_metrics(root)
    print(f"Đối chiếu đúng {counts[0]} chỉ số, {counts[1]} điểm tuần và {counts[2]} dòng dự báo.")
    if args.lap:
        check_metrics(args.lap)
        for name in ["du_doan.csv","so_sanh.csv","tuan.csv"]:
            a,b = pd.read_csv(root/name),pd.read_csv(args.lap/name)
            pd.testing.assert_frame_equal(a,b,check_exact=False,atol=1e-11,rtol=0)
            print(name, "khớp khi chạy lại")
    if args.ve:
        draw(scores)
