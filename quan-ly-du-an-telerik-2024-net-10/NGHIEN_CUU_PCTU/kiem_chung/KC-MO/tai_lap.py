"""KC-MO. Chạy từ thư mục nghiên cứu, chỉ ghi kết quả khi đối chiếu đạt."""
from pathlib import Path
from tempfile import TemporaryDirectory
from datetime import datetime
import csv, io, json, hashlib, os, platform, shutil, subprocess, sys
from importlib.metadata import version

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
KC = ROOT / "kiem_chung/KC-MO"
SRC = ROOT / "nguon_mo"
TBL = ROOT / "so_lieu/bang"
IMG = ROOT / "so_lieu/hinh"
INFO = {"time_local": datetime.now().isoformat(timespec="seconds"), "python": platform.python_version(),
        "head_base": "3d35ea7a78d63dad82d9ba5448100544b818e28e",
        "inputs":{}, "compared":{}, "versions":{}}
assert __debug__
for row in (ROOT / "requirements.txt").read_text("utf8").splitlines():
    if row.strip() and not row.startswith("#"):
        name, expected = row.strip().split("==")
        INFO["versions"][name] = version(name)
        assert INFO["versions"][name] == expected, name

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def run(*args):
    subprocess.run([sys.executable, "-B", *args], cwd=ROOT, check=True,
                   env={**os.environ, "PYTHONUTF8":"1", "OMP_NUM_THREADS":"1", "OPENBLAS_NUM_THREADS":"1"})

def compare(a,b):
    x, y = a.read_bytes(), b.read_bytes()
    assert x.replace(b"\r\n", b"\n") == y.replace(b"\r\n", b"\n"), a.name
    INFO["compared"][a.relative_to(ROOT).as_posix()]={"original":sha(a), "replay":sha(b), "same_bytes":x==y}

def verify_osf(path):
    import requests, zipfile, math, statistics
    from scipy.stats import t
    src = SRC/"hanh_vi"
    tmp = path/"tong_hop.json"
    run(src/"doi_chieu.py","--out",tmp)
    compare(src/"tong_hop.json",tmp)
    data = json.loads(tmp.read_text("utf8"))
    def download(name):
        url,digest = data["files"][name]
        r=requests.get(url,timeout=60)
        r.raise_for_status()
        assert hashlib.sha256(r.content).hexdigest()==digest
        return io.BytesIO(r.content)
    obs = data["osf_qa69d"]
    cells = {"Control":[], "Salient":[]}
    by_task={}
    count=0
    raw = io.TextIOWrapper(download("Study2_DF_OSF.csv"),encoding="utf-8-sig",newline="")
    for row in csv.DictReader(raw):
        count+=1
        if not (row["Status"]=="IP Address" and float(row["demo_age"])>=18 and
                all(row[f"consent_{k}"]=="Yes" for k in range(1,5))):
            continue
        x = statistics.mean(int(row[k]) for k in ("dv_delay","dv_procr","dv_putoff"))
        assert abs(float(row["taskDelay"])-x)<1e-7
        g = row["durSal"]
        cells[g].append(x)
        by_task.setdefault((g,row["task"]),[]).append(x)
    assert count==obs["n_raw"]==sum(map(len,cells.values()))==obs["n"]==451
    for k,v in cells.items():
        stats=obs["groups"][k]
        assert len(v)==stats["n"] and abs(statistics.mean(v)-stats["mean"])<1e-7 and abs(statistics.stdev(v)-stats["sd"])<1e-7
    for (g,task),v in by_task.items():
        assert abs(statistics.mean(v)-obs["by_task"][g][task])<1e-7
    a,b=cells["Salient"],cells["Control"]
    va,vb = statistics.variance(a)/len(a),statistics.variance(b)/len(b)
    df=(va+vb)**2/(va**2/(len(a)-1)+vb**2/(len(b)-1))
    se=math.sqrt(va+vb)
    d=statistics.mean(a)-statistics.mean(b)
    margin=t.ppf(0.975,df)*se
    p=2*t.sf(abs(d/se),df)
    for got,want in zip([d,d-margin,d+margin,p],[obs["delta"],*obs["ci95"],obs["p"]],strict=True):
        assert abs(got-want)<1e-7
    INFO["welch"]={"df":df,"se":se,"delta":d,"ci95":[d-margin,d+margin],"p":p}
    with zipfile.ZipFile(download("audit.zip")) as z:
        assert set(data["uci_475"])=={n for n in z.namelist() if n.endswith(".csv")}
        for name,meta in data["uci_475"].items():
            lines=csv.reader(io.TextIOWrapper(z.open(name),encoding="utf-8-sig",newline=""))
            labels=next(lines)
            # Đối chiếu cả tên cột trùng đã được pandas thêm hậu tố.
            for j,field in enumerate(labels):
                if labels[:j].count(field)>0:
                    labels[j]=field+".1"
            assert labels==meta["columns"] and sum(1 for row in lines if row)==meta["n"]==776
    print("OSF, UCI 475 khớp",INFO["welch"])
    return data

def replay(path):
    osf=verify_osf(path)
    for tag, script, files in [
        ("cong_suc", "sip.py", ["sai_so.csv","doi_chieu.csv","thong_tin.json"]),
        ("quy_trinh", "kiem_tra.py", ["ket_qua.csv","theo_tuan.csv","xac_minh.json"])]:
        d, orig = path/tag, SRC/tag
        d.mkdir()
        shutil.copyfile(orig/script,d/script)
        if tag=="quy_trinh":
            shutil.copyfile(orig/"uci498.zip",d/"uci498.zip")
        run(d/script)
        for fn in files:
            compare(orig/fn,d/fn)
    fv = SRC/"kiem_tra_bien"
    out = path/"kiem_tra_bien"
    run(fv/"chay.py","--out",out)
    run(fv/"kiem.py","--lap",out)
    for fn in ("du_doan.csv","tuan.csv","so_sanh.csv"):
        compare(fv/"ket_qua"/fn,out/fn)
    # Chỉ số tính lại riêng theo việc, đối chiếu cả số quan sát và thời điểm.
    detail = pd.read_csv(out/"du_doan.csv")
    scores = pd.read_csv(out/"so_sanh.csv")
    assert len(detail)==8448 and not detail.duplicated(["variant","job","method"]).any()
    for group, batch in detail.groupby("variant"):
        with (ROOT/"du_lieu/tap_S"/(group+".csv")).open(encoding="utf8") as f:
            base=pd.read_csv(io.StringIO("".join(next(f) for _ in range(1057))), parse_dates=["start","end","due"])
        assert not base.split.eq("test").any()
        val = base.query("batch >= 37 and batch <= 44")
        train = base.loc[(base.batch<37)&(base.end<val.start.min())]
        assert len(val)==192 and len(train)=={"S1":864,"S2":863}[group]
        assert set(train.job).isdisjoint(val.job) and (val.end<val.start.min()+pd.Timedelta(weeks=8)).all()
        assert (val.late==(val.end>val.due)).all()
        m = batch.merge(val[["job","batch","hours","late"]],on=["job","batch"],validate="many_to_one")
        assert len(m)==192*22
        m["mae"] = (m.hours_hat-m.hours).abs()
        m["brier"] = (m.prob-m.late)**2
        losses = m.groupby("method")[["mae","brier"]].mean()
        for r in scores[scores.variant==group].itertuples():
            val1=losses.at[r.method,r.metric]
            assert abs(r.value-val1)<1e-12 and abs(r.delta-(val1-losses.at["full",r.metric]))<1e-12
    grp = scores[scores.family=="group"]
    assert len(grp)==28 and grp.p_holm.min()==0.21875
    INFO["validation"]={"n_predictions":len(detail),"n_scores":len(scores),"min_p_holm":float(grp.p_holm.min())}
    uci = pd.read_csv(path/"quy_trinh/ket_qua.csv")
    weeks = pd.read_csv(path/"quy_trinh/theo_tuan.csv")
    for rec in uci.itertuples():
        w = weeks[weeks.cau_hinh==rec.cau_hinh]
        assert len(w)==6 and w.tuan.is_unique and w.n_danh_gia.sum()==9657 and w.qua_7ngay.sum()==2934
        assert abs(np.average(w.brier,weights=w.n_danh_gia)-rec.brier)<1e-9
        if rec.cau_hinh in ["tan_suat","tuan_gan_nhat"]:
            p = w.qua_7ngay_hoc / w.n_hoc
            loss = (w.qua_7ngay*(1-p)**2+(w.n_danh_gia-w.qua_7ngay)*p**2)/w.n_danh_gia
            assert (loss-w.brier).abs().max()<1e-9
    sip = pd.read_csv(path/"cong_suc/sai_so.csv").set_index(["rule","model"])
    differences = pd.read_csv(path/"cong_suc/doi_chieu.csv")
    for rec in differences.itertuples():
        assert abs(sip.at[(rec.rule,rec.new),"mae_h"]-sip.at[(rec.rule,rec.base),"mae_h"]-rec.delta_mae_h)<1.1e-8
    return scores, sip, uci, osf, path

def display(scores,sip,uci,osf,path):
    def vi(v,n,signed=False):
        return format(v,("+" if signed else "")+f".{n}f").replace(".",",").replace("-","−")
    rows=[["Nhóm bỏ","MAE S1","MAE S2","Brier S1","Brier S2"]]
    data = scores.set_index(["method","metric","variant"])
    for key,label in [("estimate","Dự toán giờ"),("scope","Độ khó và số việc con"),("profile","Cấp bậc và chuyên môn"),
                      ("history","Lịch sử cá nhân"),("days","Số ngày đến hạn"),("workload","Việc tồn và tải giờ"),
                      ("context","Khối, loại việc và giai đoạn")]:
        rows.append([label,*[vi(data.at[("drop_"+key,m,s),"delta"],digit,True) for m,digit in [("mae",3),("brier",4)] for s in ["S1","S2"]]])
    ext=[["Nguồn","Phương án","Chỉ số","Giá trị"]]
    for key,label in [("median","Trung vị giờ thực hiện"),("raw_estimate","Dự toán gốc"),("category","Ridge dùng loại việc"),
        ("estimate","Ridge dùng dự toán"),("estimate_category","Ridge dùng dự toán và loại việc"),
        ("estimate_category_project","Ridge thêm mã dự án vào hai nhóm trên")]:
        ext.append(["SiP",label,"MAE (giờ)",vi(sip.at[("strict",key),"mae_h"],3)])
    lookup = uci.set_index("cau_hinh")
    for key,label in [("day_du","Logistic đầy đủ"),("bo_loai","Bỏ loại dịch vụ"),("bo_uu_tien","Bỏ mức ưu tiên"),
                      ("bo_lich","Bỏ thứ và giờ"),("bo_luong_den","Bỏ số phiếu đến trong 24 giờ"),
                      ("tan_suat","Tần suất toàn bộ kỳ học"),("tuan_gan_nhat","Tần suất tuần đủ dữ liệu gần nhất")]:
        ext.append(["UCI 498",label,"Brier",vi(lookup.at[key,"brier"],6)])
    cfg=json.loads((path/"kiem_tra_bien/cau_hinh.json").read_text("utf8"))
    ov=osf["osf_qa69d"]
    ss=json.loads((path/"cong_suc/thong_tin.json").read_text("utf8"))["strict"]
    wek=pd.read_csv(path/"quy_trinh/theo_tuan.csv")
    details=[["Chỉ tiêu","Giá trị"],["OSF, số nghiên cứu",2],["OSF, tổng mẫu",ov["n"]]]
    for key in ["Control","Salient"]:
        details.extend([[f"OSF, cỡ mẫu {key}",ov["groups"][key]["n"]],[f"OSF, trung bình {key}",vi(ov["groups"][key]["mean"],3)]])
    details.extend([["OSF, Salient trừ Control",vi(ov["delta"],3)],["Mức tin cậy","95%"],["OSF, cận dưới",vi(ov["ci95"][0],3)],
                    ["OSF, cận trên",vi(ov["ci95"][1],3)],["OSF, p Welch",vi(ov["p"],5)],
                    ["Mã UCI Audit Data",475],["UCI Audit Data, số dòng mỗi tệp",osf["uci_475"]["audit_data/trial.csv"]["n"]],
                    ["Mã UCI Incident Management",498],["SiP, số việc học",ss["train"]],["SiP, số việc kiểm tra",ss["test"]],
                    ["UCI 498, số phiếu đánh giá",int(wek.loc[wek.cau_hinh=="day_du","n_danh_gia"].sum())],
                    ["UCI 498, số tuần đánh giá",wek.tuan.nunique()],["Số biến",sum(map(len,cfg["groups"].values()))],
                    ["Số tuần kiểm định",cfg["validation_weeks"][1]-cfg["validation_weeks"][0]+1],["Số nhóm",len(cfg["groups"])],
                    ["Số phép kiểm",len(scores[scores.family=="group"])],["p Holm nhỏ nhất",vi(INFO["validation"]["min_p_holm"],5)],
                    ["Số lần bootstrap theo tuần",cfg["replicates"]]])
    details=[[name, format(v,",").replace(",",".") if isinstance(v,int) else str(v)] for name,v in details]
    files=[]
    for n,tab in [(10,rows),(11,ext),(12,details)]:
        fn=TBL / f"BANG-{n}_hien_thi.csv"
        with fn.open("w",encoding="utf-8",newline="") as f:
            csv.writer(f,lineterminator="\n").writerows(tab)
        with fn.open(encoding="utf8",newline="") as f:
            assert list(csv.reader(f))==tab
        files.append(fn)
    fig=IMG/"HINH-10.png"
    shutil.copyfile(SRC/"kiem_tra_bien/anh_huong_nhom_bien.png",fig)
    assert sha(fig)==sha(SRC/"kiem_tra_bien/anh_huong_nhom_bien.png")
    files.append(fig)
    INFO["outputs"]={a.relative_to(ROOT).as_posix():sha(a) for a in files}

if __name__=="__main__":
    INFO["versions"]["requests"]=version("requests")
    for file in [SRC/"hanh_vi/doi_chieu.py",*SRC.glob("cong_suc/sip.py"),*SRC.glob("quy_trinh/kiem_tra.py"),*SRC.glob("quy_trinh/uci498.zip"),
                 *SRC.glob("kiem_tra_bien/*.py"), SRC/"kiem_tra_bien/anh_huong_nhom_bien.png",
                 SRC/"kiem_tra_bien/ket_qua/cau_hinh.json", ROOT/"src_nc/_fit.py",ROOT/"src_nc/doi_chieu_nhan.py",Path(__file__).resolve()]:
        INFO["inputs"][file.relative_to(ROOT).as_posix()]=sha(file)
    with TemporaryDirectory(prefix="pctu_kc_mo_") as space:
        display(*replay(Path(space)))
    INFO["status"]="CHỐT"
    (KC/"tai_lap.json").write_text(json.dumps(INFO,ensure_ascii=False,indent=2)+"\n","utf8")
    print(INFO["status"],len(INFO["compared"]),INFO["validation"])
