from .du_bao import du_bao_gio,du_bao_tre
from src_nc.toi_uu import solve
from types import SimpleNamespace
from collections import defaultdict
from math import isfinite
from .khoi_dau import profile

def phan_cong(dot_viec,nhan_su,cau_hinh):
    """Danh sách việc và nhân sự với giờ khả dụng đã trừ nghỉ và tồn."""
    jobs={v['job']:v for v in dot_viec}
    people={p['person']:p for p in nhan_su}
    if len(jobs)!=len(dot_viec) or len(people)!=len(nhan_su):
        raise ValueError("Trùng mã")
    rows=[]
    diagnostics = {}
    method_c = cau_hinh.get("method") == "C"
    history = list(cau_hinh["history"]) if method_c else []
    for j,v in jobs.items():
        for k,p in people.items():
            if v['project'] not in p['projects'] or not set(v.get('required',[]))<=set(p.get('skills',[])):continue
            if not isfinite(p['capacity']) or p['capacity']<0:raise ValueError("Giờ khả dụng không hợp lệ")
            pair = v.get("pairs", {}).get(k, {})
            if method_c:
                result = profile(v, p, pair, history, cau_hinh.get("k", 10))
                if result is None:
                    continue
                features, diagnostics[j, k] = result
                fields = {key: p[key] for key in ("level", "block", "backlog", "load")}
                fields.update(features)
            else:
                fields = {**p, **pair}
            rows.append(SimpleNamespace(job=j,person=k,eligible=True,capacity=p['capacity'],
                pred_hours=du_bao_gio(v,fields),pred_late=du_bao_tre(v,fields),rank=fields.get('rank'),
                H_tre=cau_hinh.get('H_tre',8),lam=cau_hinh.get('lambda',1),
                mu=cau_hinh.get('mu',10),penalty=cau_hinh.get('penalty',10000),batch=1))
    choice,status,_,_=solve(rows,'S4',42) if rows else ({},'empty',0,0)
    loads=defaultdict(float)
    for r in choice.values():loads[r.person]+=r.pred_hours
    out=[]
    for j in jobs:
        a=choice.get(j)
        eligible=[r for r in rows if r.job==j]
        if not a:
            reason='Không có thành viên phù hợp' if not eligible else 'Chưa giao trong phương án theo công suất và mức phạt'
        else:
            reason=f'{a.pred_hours:.2f} giờ, nguy cơ trễ {a.pred_late:.1%}, đã bố trí {loads[a.person]:.2f}/{a.capacity:.2f} giờ'
            ranked=[r for r in eligible if r.rank is not None]
            if ranked:
                top=max(ranked,key=lambda r:r.rank)
                if top!=a:reason+=f'. {top.person} dẫn đầu xếp hạng nhưng '+('thiếu giờ trống' if loads[top.person]+top.pred_hours>top.capacity else 'phương án xét chi phí toàn đợt')
        out.append(dict(job=j,person=a.person if a else None,reason=reason,status=status))
        if method_c and a:
            out[-1]["method_c"] = diagnostics[j, a.person]
            out[-1]["review_required"] = True
        elif method_c and not eligible:
            out[-1]["reason"] = "Cần kiểm tra thành viên, kỹ năng bắt buộc và đánh giá đầu vào trước khi giao"
    return out
