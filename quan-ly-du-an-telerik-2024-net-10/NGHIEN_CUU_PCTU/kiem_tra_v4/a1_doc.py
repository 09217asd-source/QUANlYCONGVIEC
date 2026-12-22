from pathlib import Path
import pandas as pd, subprocess
base=Path(__file__).resolve().parent
data=base/'data'
root=base.parent
def read(f):return pd.read_csv(f,float_precision='round_trip')
def export():
    data.mkdir(exist_ok=True)
    exp=root/'thuc_nghiem'
    d=read(exp/'EXP-23/theo_dot.csv')
    keys='scenario world batch model strategy'.split()
    def save(x,n):x.to_csv(data/(n+'.csv'),index=False)
    main=d.query("status!='greedy'").copy()
    cross=main.dropna(subset=['cbc_status'])
    save(cross[keys+['status','objective','cbc_status','cbc_objective','cbc_diff']],'kiem_cheo_bo_giai')
    extra=cross[keys].assign(status=cross.cbc_status,objective=cross.cbc_objective,solver='CBC',run='cross')
    cols=keys+'status gap nodes seconds objective raw_objective'.split()
    save(pd.concat([main[cols].assign(run='main',solver='HiGHS'),extra,read(exp/'EXP-24/retry.csv')[cols].assign(run='retry',solver='HiGHS')]),'bo_giai_trang_thai')
    z=d[keys[:3]+['penalty','bound']].drop_duplicates()
    assert len(z)==1560
    save(z.assign(ok=z.penalty>z.bound),'kiem_P')
    a=read(exp/'EXP-22/A01/pairs.csv.gz').query('batch==27 and eligible==1').copy()
    a['late']=(((a.raw+a.load)/8).apply(__import__('math').ceil)>a.days).astype(int)
    b=d.query("scenario=='A' and world==1 and batch==27")
    a=a['job person block level load leave capacity project kind complexity subtasks days estimate skill rank p50 ridge prob raw late'.split()].assign(lam=1,H=8,mu=10,P=int(b.penalty.iloc[0]))
    save(a,'dot_mau_W1_A_T27_dau_vao')
    v=read(exp/'EXP-23/A01.csv.gz').query('batch==27')
    out=[]
    for r in b.itertuples():
        m=v[(v.model==r.model)&(v.strategy==r.strategy)][['job','person']].merge(a,how='left',on=['job','person'])
        assert len(m)==24 and m.raw.isna().sum()==r.unassigned
        def cost(col,risk):
            peak=(m.groupby('person')[col].sum()/m.groupby('person').capacity.first()).max()
            return m[col].sum()+8*m[risk].sum()+10*peak+r.penalty*r.unassigned
        pred,actual=cost(r.model,'prob'),cost('raw','late')
        assert abs((actual if r.strategy.startswith('CL5') else pred)-r.objective)<1e-6
        out.append(m[['job','person']].assign(model=r.model,strategy=r.strategy,hours=r.hours,late=r.late,overloaded=r.overloaded,unassigned=r.unassigned,pred=pred,actual=actual))
    save(pd.concat(out),'dot_mau_W1_A_T27_lich')
if __name__=='__main__':export()
def pseudo(h,p,t,code):
    p('Nguồn chung tại 2cdf1cf, src_nc/v4_solver.py. Chi phí c bằng giờ dự báo cộng 8λ nhân xác suất trễ. Khi hòa, các cách tham lam giữ thứ tự đầu vào. Nếu hết người đủ giờ, việc được ghi nhận chưa giao.')
    for st,n,s in [
      ('CL3','49–73','Duyệt việc theo đầu vào.|Lọc người hợp lệ còn đủ giờ dự báo.|Giao cho người có điểm đúng hạn rank cao nhất.'),
      ('CL6','49–73','Duyệt việc theo đầu vào.|Lọc người hợp lệ còn đủ giờ dự báo.|Chọn giờ dự báo thấp nhất rồi cập nhật tải.'),
      ('CL7','49–73','Xếp tăng theo số người khả thi ban đầu, sau đó theo hạn.|Lọc lại theo tải hiện tại.|Chọn c nhỏ nhất rồi cập nhật tải.'),
      ('CL8','49–73','Tính lại độ tiếc bằng c thứ hai trừ c nhỏ nhất.|Một ứng viên nhận +∞, không ứng viên nhận −∞.|Chọn việc tiếc nhất và người có c nhỏ nhất.|Cập nhật tải rồi lặp tới hết việc.'),
      ('CL8+','75–102','Khởi tạo lịch CL8.|Thử chuyển một việc hoặc đổi hai việc, loại lịch vượt tải.|Tính cả phạt bỏ việc và thay đổi tải đỉnh.|Áp dụng bước giảm mạnh nhất trên 10⁻⁸ và lặp đến khi dừng.'),
      ('CL4','114–173','Tạo biến nhị phân giao hoặc bỏ việc và biến tải đỉnh.|Ràng buộc mỗi việc một lựa chọn và tải theo giờ dự báo.|Giảm tổng c cộng P mỗi việc bỏ và μ nhân tải đỉnh.|Giải HiGHS rồi kiểm lại lịch nguyên.'),
      ('CL4R','31–41','Thiết kế dự kiến, chưa chạy vì chưa có cột P80.|Dành chỗ theo giá trị lớn hơn giữa P50 và P80.|Giữ chi phí P50 và giải như CL4.'),
      ('CL5a','103–173','Tính chi phí và tải đỉnh từ giờ và nhãn thật.|Giữ ràng buộc sức chứa và giờ dự báo.|Giải với biến chuyển trạng thái chậm trong C.'),
      ('CL5b','103–173','Dùng giờ thật cho cả chi phí lẫn ràng buộc.|Trừ gián đoạn khỏi sức chứa, xét trạng thái chậm trong C.|Giải rồi kiểm lại lịch trên miền thật.')]:
        h(st+' · src_nc/v4_solver.py dòng '+n+' · 2cdf1cf')
        code(s.replace('|','\n'))

def model(h,p,t,code):
    h('Cách sinh Mô phỏng C')
    p('Mỗi thế giới w có 52 tuần, 12 người và 24 việc mỗi tuần. Hai bộ sinh NumPy có hạt 41200 + w và 51200 + w. Mã người, khối, cấp và kỹ năng dùng các hoán vị riêng của 0–11. Khối lấy dư 3, cấp bằng 1 cộng phần dư 4. Hệ số riêng của người bằng exp(0,200 Z) với Z chuẩn tắc cố định suốt thế giới.')
    p('Mỗi tuần nghỉ 0, 8 hoặc 16 giờ với xác suất 0,800, 0,150 và 0,050. Tải cũ L bằng tích hai số nguyên đều trên 0–3 và 2–4. Giờ trống bằng 40 − L − giờ nghỉ. Gián đoạn D lấy thêm 4 giờ với xác suất 0,200. Sức chứa thật trừ tiếp D.')
    p('Loại k, độ khó c, số việc con s, dự án và hạn ngày lần lượt đều rời rạc trên 0–3, 1–4, 1–5, 0–2 và 1–5. Với xác suất 0,150, hạn đổi ±1 ngày đồng xác suất. Dự toán E làm tròn hai chữ số từ (2 + 2,800c + 0,650s) exp(0,200 Z mới).')
    p('Với mã kỹ năng q, mức phù hợp m bằng 1 khi q mod 4 = k. Nếu khác, m bằng 0,500 khi q + k chia hết cho 3 và 0,750 nếu còn lại. Khối phải khác mã dự án và việc khó cấp 4 cần m ≥ 0,750. Lịch sử lấy một người đều trong nhóm hợp lệ cho mỗi việc.')
    p('Đặt u = min(kinh nghiệm, 20)/20. Nền B = 0,760E + 0,950c + 3(1 − m) + 0,140L − 0,700 cấp − 1,200u. Nhân max(0,500, B) với hệ số riêng và exp[σ(0,600 Z việc + 0,800 Z cặp)]. Hai nhiễu chuẩn tắc độc lập, nhiễu việc dùng chung. σ lấy từ SiP, dùng đủ độ chính xác khi sinh. Làm tròn ba chữ số rồi chặn dưới 0,001 giờ.')
    p('Nếu tổng giờ trước điều chỉnh vượt 90% sức chứa thật, nhân giờ từng việc của người đó với 1,100 và làm tròn ba chữ số. Trễ khi số ngày làm tròn lên từ (giờ cuối + L + D)/8 lớn hơn hạn đã đổi.')

def limits(h,p,t,code):
    p('SiP chỉ hiệu chỉnh độ phân tán. Tốc độ riêng, cú sốc chung, ngưỡng chậm và xác suất thay đổi hạn là giả định. Lịch sử được chọn đều trong nhóm hợp lệ nên có thể khác cách quản lý chọn người ngoài thực tế.')
    p('CL5a có thể vượt sức chứa thật. CL5b áp dụng miền khả thi khác CL4. Chênh lệch giờ cộng chi phí trễ không bao gồm việc bỏ và tải đỉnh, do đó có thể âm. Cần đọc cùng số việc chưa giao.')
    p('Lịch khả thi vẫn có thể lệch mục tiêu do làm tròn biến hoặc dừng sớm. Các trường hợp mismatch chưa xác định nguyên nhân và chưa chứng nhận tối ưu. Lần giới hạn nút chỉ dùng để kiểm tra độ ổn định.')

def appendix(h,p,t,code):
    for title,path,a,b in [
      ('Sinh giờ và nhãn C','src_nc/v4_data.py',32,86),
      ('Độ tiếc và cải thiện lịch','src_nc/v4_solver.py',49,102),
      ('MILP dùng chung cho CL4 và hai lịch biết trước','src_nc/v4_solver.py',114,173),
      ('CL5b · trạng thái thật','src_nc/v4_solver.py',11,19),
      ('CL5b · kiểm tra miền thật','src_nc/v4_solver.py',103,112),
      ('Khoảng tin cậy và nhãn','kiem_chung/the_gioi_v4.py',1,50),
      ('Kiểm tra thay đổi tương lai','tests/test_v4.py',25,39)]:
        h(title)
        p(f'{path} · {a}–{b} · 2cdf1cf')
        content=subprocess.check_output(['git','show','2cdf1cf:./'+path],cwd=root).decode('utf-8-sig')
        code('\n'.join(content.splitlines()[a-1:b]),start=a)

def sample(h,p,t,code):
    a=read(data/'dot_mau_W1_A_T27_dau_vao.csv')
    b=read(data/'dot_mau_W1_A_T27_lich.csv')
    def table(frame,cols,labels):
        def fmt(x):return f'{x:.3f}'.replace('.',',') if isinstance(x,float) else str(x)
        t([labels.split()]+[[fmt(x) for x in row] for row in frame[cols.split()].drop_duplicates().itertuples(index=False,name=None)])
    p('A01 dùng đúng world = 1 trong tệp gốc, tuần 27. λ = 1, H = 8 giờ, μ = 10, P = 2213. Mã việc rút gọn bằng cách bỏ J27_. Các bảng làm tròn, khi tính lại dùng CSV đầy đủ.')
    a.job=a.job.str[-2:]
    h('Người và kỹ năng')
    p('Bốn cột cuối là độ phù hợp theo loại 0 đến 3. Dấu — chỉ loại không có cặp hợp lệ trong tuần.')
    m=a.pivot_table(index='person',columns='kind',values='skill',aggfunc='first').reindex(columns=range(4)).fillna('—')
    m.columns=['k0','k1','k2','k3']
    table(a.join(m,on='person').sort_values('person'),'person block level capacity k0 k1 k2 k3','Người Khối Cấp Trống K0 K1 K2 K3')
    h('Việc và hạn tính bằng ngày')
    table(a,'job project kind complexity subtasks days estimate','Việc Dự_án Loại Khó Con Hạn Giờ')
    h('Cặp hợp lệ và kết quả thật')
    table(a,'job person p50 ridge prob raw late','Việc Người P50 Ridge P(trễ) Giờ_thật Trễ')
    h('Lịch theo thứ tự việc 00 đến 23')
    p('Mỗi hàng ghi sáu người theo thứ tự việc. NONE là chưa giao. Với CL4 ghi thêm mô hình, các dòng còn lại dùng P50 làm mốc dự báo.')
    rows=[['Lịch','Việc','1','2','3','4','5','6']]
    for (s,k),g in b.groupby(['strategy','model'],sort=False):
        for i in range(0,24,6):
            rows.append([s+(' '+k if s=='CL4' else ''),f'{i:02}–{i+5:02}',*g.sort_values('job').person.tolist()[i:i+6]])
    t(rows)
    h('Điểm từng lịch')
    p('Hai điểm bằng tổng giờ cộng 8 lần tổng xác suất hoặc số việc trễ, cộng 10 lần tỷ lệ tải cao nhất và 2213 mỗi việc bỏ. Bốn chỉ số giữa dùng kết quả thật. Quá là số người quá tải.')
    table(b,'strategy model hours late overloaded unassigned pred actual','Lịch Mô_hình Giờ Trễ Quá Bỏ Dự_báo Thật')
