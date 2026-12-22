from pathlib import Path
import json,inspect
D=Path(__file__).resolve().parent
style=(D.parent/'dung.py').read_text(encoding='utf-8-sig').split('args=h,p,t,code')[0]
exec(style.replace('import a1_doc as a','').replace('os.chdir(D.parent)','os.chdir(D.parents[1])').replace('KIỂM TRA THUẬT TOÁN VÀ DỮ LIỆU','NHÂN SỰ MỚI     /     NC5').replace('CHƯA CHỐT V4','MÔ PHỎNG    •    NC5'))
def fmt(x,digits=3):
 if pd.isna(x):return '—'
 return n(x,digits)
def multi(df,group,columns,titles=None,k=8,w=None):
 z=df.pivot(index=group,columns='metric',values='mean').reindex(columns=columns).reset_index()
 t([titles or group+columns]+[[*r[:len(group)],*[fmt(x) for x in r[len(group):]]] for r in z.itertuples(index=False,name=None)],k,w)
def put(a):return json.loads(read(D/a))
def triplet(a):return ' / '.join(fmt(x) for x in a)
def elements(df):
 return df.sort_values('scenario')['mean']
def ci(r):return '['+fmt(r.lo)+' – '+fmt(r.hi)+']'
a,w,g,sen,old=[b(i) for i in [25,26,27,29,30]]
a0=a[a.model=='KL0']
c=w[(w.scenario=='C')&(w.kl=='KL0')]
c8=c[c.strategy=='CL8+'].set_index('metric')['mean']
u=g[(g.scenario=='C')&(g.kl=='KL4')].set_index('metric')
def change(r):return fmt(u.loc[r,'delta'])
ms=sen[(sen.scenario=='C')&(sen.metric=='M2')]
fmtmax=fmt(ms['mean'].max())
fmtmin=fmt(ms['mean'].min())
ok=csv('kiem_P_nsm')
sol=csv('bo_giai_nsm')
assert len(a)==81 and len(g)==36 and len(sol)==7800 and len(ok)==35880
# T1 only
styl(doc.add_paragraph().add_run('Nhân sự mới khi chưa có lịch sử công việc'),20,'123D56',True)
h('0. Tóm tắt NC5     /     T1 che lịch sử, T2 theo dõi nhiều tuần')
p('T1 lần lượt che lịch sử từng người trong ba mô phỏng A, B, C. Các giá trị ngăn bằng dấu / theo thứ tự A, B, C. T2 cần mô phỏng nhân viên gia nhập đội qua nhiều tuần.')
t([['Câu hỏi','Kết quả','Nhãn','Bảng'],
['Q1 • Sai số','KL0 sai tuyệt đối '+triplet(elements(a0[a0.metric=='mae']))+' giờ. Lệch có dấu '+triplet(elements(a0[a0.metric=='bias']))+' giờ. Dấu âm là dự báo thiếu.','Mô tả','25'],
['Q2 • Phân việc','Với CL8+ và KL0 ở C, trung bình vượt '+fmt(c8.M2)+' giờ và không nhận việc trong '+fmt(c8.M3*100,1)+'% đợt có việc phù hợp.','Mô tả','26'],
['Q3 • Đánh đổi','Ở C, CL8+ dùng KL4 thay KL0 làm giờ vượt thay đổi '+change('M2')+' và điểm đội thay đổi '+change('M4')+'.','M2 • '+u.loc['M2','label']+'\nM4 • '+u.loc['M4','label'],'27, 30'],
['Q4 • Hòa nhập','Chưa trả lời. Cần dữ liệu T2 để xác định số việc trước khi sai số ngang người cũ.','Chưa đo','28'],
['Q5 • Độ nhạy','Ở C, giờ vượt của CL8+ dùng KL4 nằm trong khoảng '+fmtmin+' đến '+fmtmax+' khi đổi từng tham số. Chưa đo ρ và số người mới.','Mô tả','29']],10,[18,53,19,10])
h('Tiến độ và bằng chứng')
t([['Bước','Trạng thái','Căn cứ'],['1 • Hiện trạng','Đã kiểm','BANG-24 và KC-NSM-01, vector P14.'],['2 • Khóa kế hoạch','Đã khóa','A1 và A2 cùng xác nhận SHA-256 trước khi chạy.'],['3 • T1','Đã tính','EXP-25 có 20 thế giới mỗi tập, 26 tuần đánh giá.'],['4 • T2','Chưa làm','Đang chờ mô phỏng liên tuần hoàn tất.'],['5 • Độ nhạy','Đã tính T1','CL8+ ở C, thay k, hệ số sức chứa và Q.'],['6 • Minh họa','Đã chạy','VD-NGUOI-MOI, lịch CL8+ và điểm dự kiến.'],['7 • Cận phạt','Đã đo',str(ok['pass'].sum())+' / '+str(len(ok))+' dòng thỏa bất đẳng thức.']],10,[28,20,52])
h('Cách đọc kết quả')
p('Ở cả ba tập, CL8+ kết hợp KL4 làm tỷ lệ bỏ rơi về 0 trong T1 (Có cơ sở). Mức phạt khi người mới không có việc góp phần giải thích kết quả này. Chưa đủ bằng chứng để kết luận số giờ vượt và điểm đội cùng giảm.')
H('1. Khi chưa có lịch sử, mô hình dùng gì?')
h('BANG-24    /    Giá trị đầu vào khi n = 0')
m=b(24)
t([['Biến','Nguồn','Lịch sử rỗng','Kiểu','Mã nguồn']]+m.values.tolist(),9,[16,21,32,10,21])
p(read(D/'BANG-24.md').split('\n')[0])
h('Kiểm thử gốc • tests/test_v4.py, dòng 15–17')
code('\n'.join(read('tests/test_v4.py').splitlines()[14:17]),15)
h('KC-NSM-01    /    Vector của P14 ở A00')
v=put('KC-NSM-01.json')
p('A2 huấn luyện bộ biến đổi trên 480 dòng của tập học và đối chiếu từng thành phần với phép tính tay. Cột không được kích hoạt có giá trị 0. Biến số đã chuẩn hóa có thể âm dù giá trị gốc là 0.')
vec=[[f.replace('.',','),fmt(x,6)] for f,x in zip(v['features'],v['vector'])]
t([['Thành phần','Giá trị','Thành phần','Giá trị']]+[x+y for x,y in zip(vec[:13],vec[13:])],8,[32,18,32,18])
H('2. Kế hoạch và các lần lệch')
p('Ngày 20/12/2026, kế hoạch 278bffe được A2 xác nhận tại 6a9a3dd. A1 khóa tại 2a86216 trước EXP-25. SHA-256 của KE_HOACH_NSM.md')
p(sha(D/'KE_HOACH_NSM.md'))
h('Chọn k trước tuần 27')
k=put('k.json')
t([['k','MAE kiểm định, giờ','Quyết định']]+[[key,fmt(score,6),'Khóa tại b384553' if int(key)==k['k'] else 'Không chọn'] for key,score in k['scores'].items()],10)
p('Trong tuần 21–26, k = 20 cho sai số tuyệt đối trung bình nhỏ nhất. Hệ số Z = n / (n + k) tăng khi có thêm việc hoàn thành. Khi n = 0, Z = 0 nên KL2 và KL3 dùng cùng dự báo.')
h('Năm phương án cho người có dưới 10 việc')
t([['Mã','Giờ dự kiến','Xử lý khi phân công'],['KL0','Trung vị dự báo P50','Dùng nguy cơ trễ từ mô hình.'],['KL1','Dự toán E','Áp dụng luật trễ.'],['KL2','E × r_g','Áp dụng luật trễ.'],['KL3','E × [Z × r_j + (1 − Z) × r_g]','Pha dần kinh nghiệm cá nhân vào mức nhóm.'],['KL4','Như KL3','Giới hạn 70% sức chứa, phạt 20 điểm nếu bỏ rơi. Loại việc khó cấp 4 khi n < 5.']],10,[10,36,54])
p('Luật trễ đánh dấu trễ nếu (giờ dự kiến + tải tồn) / 8 làm tròn lên vượt số ngày hạn. r_j là trung bình nhân của tỷ số giờ thực trên dự toán ở các việc đã hoàn thành trước đợt giao.')
p('r_g lấy cùng tỷ số trên dữ liệu học tuần 1–20 sau khi loại người bị che. Ưu tiên cùng khối, cùng cấp và kinh nghiệm không quá 5. Nếu có dưới 30 dòng, lần lượt bỏ ngưỡng kinh nghiệm, giữ cùng cấp rồi dùng toàn bộ.')
h('Phạm vi thực hiện')
p('T1 che lần lượt từng người khi dự báo. Khi phân công, mỗi tuần chỉ che một người theo vòng luân phiên. Tải đã biết vẫn được giữ. Dãy KL3 ở 1, 3, 5, 10 việc mở lại lịch sử có sẵn để tham khảo. Dãy này không đo quá trình học của một nhân viên vừa gia nhập.')
p('Đợt không có việc hợp lệ độ khó ≤ 3 được loại khỏi mẫu M3. Mẫu số tải tối thiểu 0,001 giờ. Nếu trung bình tải bằng 0, quy ước CV = 0.')
p('T2 và các phép thử phụ thuộc T2 chưa có số liệu. Không gộp họ 12 phép T2 vào họ 36 phép T1. Các kết quả bên dưới chỉ áp dụng cho mô phỏng.')
H('3. T1    /    Che lịch sử và đo tác động')
h('BANG-25    /    Sai số dự báo trên cặp hợp lệ • Mô tả')
p('Đơn vị là giờ. Lệch bằng dự báo trừ giờ thực trước hiệu ứng quá tải. Tỷ số MAE lấy từng thế giới chia cho mốc v4 có lịch sử, sau đó lấy trung bình. Với KL3, n là số việc gần nhất được phép xem. Dấu — tại mốc v4 chỉ lịch sử đầy đủ.')
for v,d in a.groupby('scenario'):
 s=d.pivot(index=['model','n'],columns='metric',values='mean')
 e=d[d.metric=='mae'].set_index(['model','n'])
 t([['Tập '+v,'n','MAE','Khoảng 95% MAE','Lệch','MAE / v4']]+[[model,'—' if model=='v4' else k,fmt(r.mae),ci(e.loc[model,k]),fmt(r.bias),fmt(r.ratio)] for (model,k),r in s.iterrows()],9,[15,9,15,29,15,17])
 p('')
p('Mốc v4 dùng P50 có lịch sử. Ridge là đối chứng tuyến tính. Các ước lượng dưới đây trung bình đều theo thế giới. Khoảng 95% lấy hai phân vị 2,5% và 97,5% của 100000 lần lấy mẫu lại với hạt 42.')
for v,d in w.groupby('scenario'):
 H('3.1. BANG-26    /    Tập '+v+' • Mô tả')
 p('M1 là sai số tuyệt đối, M1b là lệch có dấu và M2 là giờ vượt sức chứa thật. M3 là tỷ lệ không được giao việc khi có ít nhất một việc hợp lệ độ khó ≤ 3. M4 là tổng giờ thật của đội cộng 8 lần số việc trễ.')
 multi(d,['strategy','kl'],['M1','M1b','M2','M3','M4','unassigned','overloaded','lost_candidates'],['Lịch','Cách','M1','M1b','M2','M3','M4','Chưa giao','Quá tải','Mất hết'],9)
 h('M5 • Người mới và M6 • Người cũ trong BANG-30')
 m=pd.concat([d,old[old.scenario==v]])
 multi(m,['strategy','kl'],['jobs','hours','load','late','hard','cv','max_over'],['Lịch','Cách','Việc','Giờ','Tải','Trễ','Khó 4','CV cũ','Vượt cũ'],9)
 p('Tải là giờ thực chia cho sức chứa thực. Khó 4 là tỷ lệ trong số việc được giao. CV đo độ phân tán tương đối của tải người cũ. Vượt cũ lấy số giờ vượt lớn nhất trong nhóm mỗi đợt. Mất hết đếm việc mất toàn bộ ứng viên sau khi lọc.')
H('3.2. BANG-27    /    Hiệu ghép cặp trên CL8+')
p('Δ bằng phương án xét trừ KL0. Âm chỉ mức giảm. Cột cùng dấu đếm thế giới có hiệu cùng dấu với Δ. Khoảng hiển thị dùng ngưỡng Holm theo hạng trong họ 36 phép. p Holm làm tròn tới 4 chữ số nên 0,0000 vẫn có thể lớn hơn 0.')
p('“Có cơ sở” cần p Holm ≤ 0,05 với khoảng đã chỉnh loại 0 và ít nhất 18/20 thế giới cùng dấu. Đạt một điều kiện ghi “Gợi ý”, không đạt cả hai ghi “Không có cơ sở”. Hai chuỗi toàn 0 ghi “Không khác biệt”.')
for v,d in g.groupby('scenario'):
 h('Tập '+v)
 t([['Cách','Đo','KL0','Giá trị','Δ','Khoảng Holm','Cùng dấu','p Holm','Nhãn']]+[[r.kl,r.metric,fmt(r.base),fmt(r.value),fmt(r.delta),fmt(r.lo_holm)+' đến '+fmt(r.hi_holm),r.same,fmt(r.p_holm,4),r.label] for r in d.itertuples()],8,[8,7,10,10,10,21,8,10,16])
H('4. T2    /    Theo dõi người mới qua nhiều tuần')
h('BANG-28 và bảng theo tuần • Chưa làm')
p('Mô phỏng liên tuần của mục 3.8 cần chuyển giờ còn nợ và việc chưa giao sang tuần sau, đồng thời chỉ ghi lịch sử khi công việc đã hoàn thành. Chưa có kết quả đầy đủ để xác định thời điểm hòa nhập.')
p('NSM-Q4 • Chưa trả lời. Cần đo sai số trên cửa sổ 5 việc và đối chiếu với 110% MAE của người cũ. Mở lại lịch sử của người cũ trong T1 không đáp ứng điều kiện này.')
h('5. BANG-29    /    Độ nhạy của KL4 trên CL8+ ở C')
p('Mỗi lần chỉ thay một tham số. Dòng base dùng k = 20, hệ số sức chứa 0,7 và Q = 20. Tất cả đối chiếu ở đây mang nhãn Mô tả. Hệ số chậm ρ và quy mô nhóm mới cần T2.')
ss=sen[(sen.scenario=='C')&(sen.kl=='KL4')&(sen.strategy=='CL8+')]
ss=ss.copy()
ss['variant']=ss.variant.str.replace('.',',',regex=False).str.replace('factor','Hệ số').str.replace('q=','Q=')
multi(ss,['variant'],['M1','M2','M3','M4','unassigned','overloaded','lost_candidates'],['Cấu hình','Sai số','Giờ vượt','Bỏ rơi','Điểm đội','Chưa giao','Quá tải','Mất hết'],9)
h('Tác động lên số việc và tải')
multi(ss,['variant'],['jobs','hours','load','late','hard','cv','max_over'],['Cấu hình','Việc','Giờ','Tải','Trễ','Khó 4','CV cũ','Vượt cũ'],9)
p('Ở n = 0, Z luôn bằng 0 nên riêng việc thay k không thay đổi dự báo. Chỉ khi người mới hoàn thành việc đầu tiên, sức nặng của kinh nghiệm cá nhân mới khác nhau theo k.')
p('Khi Q = 0, tỷ lệ bỏ rơi ở C là 11,5%. Q = 20 và 50 cho cùng tỷ lệ 0%. Không có lợi ích quan sát được về tỷ lệ này khi tăng Q từ 20 lên 50.')
H('6. Ví dụ VD-NGUOI-MOI')
p('Thêm M04, nhân viên khối K1 cấp 1 có kỹ năng web, vào VD-MINH-HOA. Ví dụ giữ nguyên đầu vào của ba người ban đầu. Ba việc dưới đây phù hợp với M04. Dự toán E là trung vị dự báo gốc. Điểm và giờ là giá trị dự kiến.')
def vd(f):return pd.read_csv(D/('vd_'+f+'_hien_thi.csv'),sep=';',dtype=str).values.tolist()
t([['n','Việc','E','KL0','KL1','KL3']]+vd('du_bao'),10)
h('Lịch CL8+ theo từng việc')
t([['n','Cách','Việc','Người','Giờ','Chi phí cặp']]+vd('lich'),10)
h('Toàn đội')
t([['n','Cách','Giờ','Điểm dự kiến']]+vd('tong'),10)
p('Cả hai mức lịch sử đều cho cùng quyết định. KL0 giao phần Giao diện cho Mai. KL4 chuyển việc đó cho M04. Khi n = 3, giờ dự kiến của đội tăng nhưng điểm giảm vì chi phí cặp và mức tải cũng tham gia tính điểm.')
p('Tệp src_nc/nsm_vd.py ở e05f9db gọi phan_cong để lọc tư cách, kết nối dự báo P50 A00 với CL8+ của NC5. Đây là bài minh họa quy tắc giao việc.')
H('7. Kết luận NC5 và giới hạn')
p('Trong mô phỏng, với giả định ρ = 1,2 giảm dần ảnh hưởng tới việc thứ 10 ở T2 và nhóm tương đương = cùng khối, cùng cấp, kinh nghiệm ≤ 5 trước khi nới điều kiện, T1 chỉ đánh giá trường hợp che lịch sử. T1 không áp dụng hệ số chậm ρ. Cấp 1 là giả định về nhân viên gia nhập ở T2.')
h('Q1 • Sai số và chiều lệch')
for v,d in a0.groupby('scenario'):
 r=d.set_index('metric')['mean']
 p(f'{v} • MAE {fmt(r.mae)} giờ, dự báo '+('thiếu ' if r.bias<0 else 'thừa ')+fmt(abs(r.bias))+' giờ trung bình. Tỷ số MAE so với mốc có lịch sử là '+fmt(r.ratio)+'.')
h('Q2 • Khi KL0 phân việc cho người chưa có lịch sử')
multi(w[w.kl=='KL0'],['scenario','strategy'],['M2','M3','jobs','load','late'],['Tập','Lịch','Giờ vượt','Bỏ rơi','Số việc','Tải','Trễ'],9)
p('Giờ vượt và bỏ rơi đo hai rủi ro khác nhau. Một chiến lược có thể dồn việc vào một số tuần và bỏ trống ở các tuần khác. Giá trị trung bình không cho biết từng cá nhân bị ảnh hưởng ra sao.')
h('Q3 • KL4 trừ KL0 khi giữ nguyên CL8+')
t([['Tập','Giờ vượt','Tỷ lệ bỏ rơi','Điểm đội']]+[[v,*[fmt(y.delta)+'\n'+y.label for y in d[d.metric!='M1'].sort_values('metric').itertuples()]] for v,d in g[g.kl=='KL4'].groupby('scenario')],10)
p('Q4 còn mở. Với Q5, giá trị trung bình theo từng mức được trình bày trong BANG-29. Không dùng kết quả ở một mức sức chứa để suy rộng sang đội thực tế.')
H('8. Những điều nhóm chưa chắc')
h('Giới hạn của cách che lịch sử')
p('T1 biết trước sức chứa và tải tồn. Trong dự án thật, hai đại lượng này có thể được ước lượng thiếu chính xác. Mức nhóm sau khi nới điều kiện cũng có thể gồm những người làm công việc khác. Sai số KL2 vì thế phụ thuộc vào cấu trúc đội.')
h('Cách hiểu điểm toàn đội')
p('Điểm M4 bỏ qua việc chưa giao và tải đỉnh. Nếu một lịch bỏ nhiều việc thì điểm có thể giảm dù dịch vụ kém đi. Cần xem đồng thời hai cột Chưa giao và Quá tải của BANG-26 cùng CV và giờ vượt của người cũ trong BANG-30.')
h('Ràng buộc và bộ giải')
p('Phạt Q tạo động lực giao việc. Q không bảo đảm có việc hợp lệ khi người mới thiếu sức chứa. CL3 và CL6 không trực tiếp tối thiểu hóa điểm sau phạt như CL4. Đọc giới hạn giải cùng kết quả thay vì mặc định mọi lịch đều tối ưu.')
sub=sol[sol.strategy=='CL4']
t([['Tập','Trạng thái CL4','Số lần','Gap lớn nhất','Thời gian tối đa, giây']]+[[v,status,len(d),fmt(d.gap.max(),6),fmt(d.seconds.max())] for (v,status),d in sub.groupby(['scenario','status'])],10)
p('Cận phạt từng lịch được ghi tại kiem_P_nsm.csv. Chi tiết trạng thái trong bo_giai_nsm.csv. Điều kiện tái lập của phần này tập trung vào CL8+. Các sai lệch CL4 trong báo cáo v4 trước đó vẫn giữ nguyên trạng thái.')
p('Trong 7800 lần chạy CL4, HiGHS trả về 7793 kết quả khớp trong ngưỡng 10⁻⁶. Bảy lần còn lại sai khác tối đa 0,000002899 điểm so với tính trực tiếp từ lịch. Không có lần nào chạm hạn thời gian. Báo cáo dùng điểm tính lại.')
h('Kiểm tra khả năng lặp lại')
replay=csv('nsm_tai_lap') if (Z/'nsm_tai_lap.csv').exists() else pd.DataFrame([put(x.resolve()) for x in Path('thuc_nghiem/EXP-25').glob('*/replay.json')])
p(f'Đã đối chiếu {len(replay)} thế giới, gồm {replay.n.sum()} lịch CL8+ cấu hình chính và các biến thể. Kiểm tra từng ánh xạ việc – người và điểm dự kiến trước khi ghi mã băm. Xem nsm_tai_lap.csv.')
h('KC-NSM-02 • Tính lại độc lập')
p('A2 kiểm tra 35880 lịch, 6458029 cặp và 861120 lượt việc. Sai lệch điểm tối đa 7,28 × 10⁻¹² so với điểm tính từ lịch. Trong 720 lượt loại người, 603 phải nới tới cùng cấp, 104 lấy cùng khối và cấp, chỉ 13 lượt đủ mẫu kinh nghiệm thấp.')
H('Phụ lục A    /    Quy tắc dự báo và phân công')
import ast
src=Path('src_nc/nsm.py')
rev=subprocess.check_output(['git','log','-1','--format=%h','--',str(src)],text=True).strip()
p(f'Mã {src} • commit {rev}. Cột trái ghi số dòng gốc. Dòng dài được ngắt khi hiển thị.')
raw=read(src)
for func in ast.parse(raw).body:
 if isinstance(func,ast.FunctionDef) and func.name in ['gm','groups','blend','masked','options','milp','refine','schedule','solve','assign']:
  h(func.name)
  code('\n'.join(raw.splitlines()[func.lineno-1:func.end_lineno]),func.lineno)
H('Phụ lục B    /    Tính tay một đợt C01, tuần 27')
i,j=csv('nsm_dot_mau_dau_vao'),csv('nsm_dot_mau_lich')
new=i[i.moi==1]
p('P04 đóng vai nhân viên mới. Mã việc bỏ tiền tố J27_. Dự báo dùng đơn vị giờ. Các cột KL0–KL4 chỉ giờ dự báo trước khi giới hạn sức chứa. Cột Giữ cho biết cặp còn được phép giao dưới KL4. Dùng dữ liệu đầy đủ trong ZIP để tránh sai số làm tròn.')
r=new.iloc[0]
p(f'n = {int(r.n_truoc)}, Z = {fmt(r.Z)}, r_g = {fmt(r.r_g,6)}, r_j = {fmt(r.r_j,6)}. Sức chứa KL0 là {fmt(r.cap_KL0)} giờ, KL4 là {fmt(r.cap_KL4)} giờ.')
t([['Việc','Khó','E','KL0','KL1','KL2','KL3','KL4','Giữ']]+[[r.job[-2:],r.complexity,fmt(r.estimate),*[fmt(getattr(r,'h_KL'+str(k))) for k in range(5)],r.allowed_KL4] for r in new.itertuples()],9)
h('CL8+ • Năm lịch và kết quả toàn đội')
out=j[j.strategy=='CL8+']
t([['Cách','Giờ thực','Trễ','Quá tải','Bỏ','Điểm dự kiến','M4']]+[[model,fmt(r.hours),r.late,r.overloaded,r.unassigned,fmt(r.pred),fmt(r.actual)] for model,r in out.groupby('model').first().iterrows()],9)
p('M4 cộng giờ thực và 8 lần số việc trễ. Với giờ thực, cộng riêng giờ gốc theo người rồi dùng cột giờ chậm cho toàn bộ việc của người đó nếu tổng vượt 90% sức chứa thật. Số giờ chậm có thể bằng giờ gốc.')
H('Phụ lục B    /    Lịch CL8+ dưới KL4')
h('Người nhận và chi phí dự kiến')
d=out[out.model=='KL4'].merge(i,on=['job','person'],how='left',suffixes=['','_x'])
cost=d.h_KL4+d.prob_KL4*8
t([['Việc','Nhận','Giờ','P trễ','Chi phí','Sức chứa','Gốc','Chậm','Thực','Trễ']]+[[r.job[-2:],str(r.person) if pd.notna(r.person) else 'Bỏ',fmt(r.h_KL4),fmt(r.prob_KL4,6),fmt(c),fmt(r.cap_KL4),fmt(r.raw),fmt(r.slow),fmt(r.h_actual),r.late_actual] for c,r in zip(cost,d.itertuples())],8)
peak=(d.groupby('person').h_KL4.sum()/d.groupby('person').cap_KL4.first()).max()
x=d.iloc[0]
miss=1-int(d.person.eq('P04').any())
p(f'Điểm dự kiến bằng tổng chi phí cặp {fmt(cost.sum(),6)} + 10 × tải đỉnh {fmt(peak,6)} + {int(x.unassigned)} × P ({int(x.P)}) + {miss} × Q ({int(x.Q)}). Kết quả là {fmt(x.pred,6)} điểm.')
p(f'Đối chiếu giờ thực • {fmt(d.h_actual.sum())} giờ + 8 × {int(d.late_actual.sum())} việc trễ = {fmt(x.actual)} điểm.')
assert abs(d.h_actual.sum()+8*d.late_actual.sum()-x.actual)<.01
assert abs(cost.sum()+10*peak+x.P*x.unassigned+miss*x.Q-x.pred)<.01,(cost.sum(),peak,x.pred)
h('Tự tính chỉ số người mới')
m2=max(0,d.loc[d.person=='P04','h_actual'].sum()-new.iloc[0].true_cap)
p(f'P04 nhận {d.person.eq("P04").sum()} việc. M2 = {fmt(m2)} giờ. Trong đợt có việc hợp lệ độ khó ≤ 3, M3 = {miss}. Tính M1 trước khi loại việc khó bằng trung bình của |KL4 − giờ gốc| trên các cặp đủ điều kiện ngay từ đầu.')
out=D/'BAO_CAO_NHAN_SU_MOI.docx'
doc.save(out)
if 'pdf' in sys.argv:
 import win32com.client
 app=win32com.client.DispatchEx('Word.Application')
 app.Visible=False
 app.DisplayAlerts=0
 try:
  word=app.Documents.Open(str(out),ReadOnly=True)
  word.ExportAsFixedFormat(str(out.with_suffix('.pdf')),17)
  word.Close(False)
 finally:
  try:app.Quit()
  except Exception:pass

