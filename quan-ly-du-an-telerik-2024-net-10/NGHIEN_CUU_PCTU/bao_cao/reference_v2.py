"""Phụ lục dùng chung cho báo cáo và kịch bản. Chạy py -3.11 bao_cao/reference_v2.py."""
from pathlib import Path
from io import BytesIO
from docx import Document
from docx.shared import Pt, RGBColor, Cm
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
import matplotlib
matplotlib.use('Agg')
from matplotlib.mathtext import math_to_image
from matplotlib.font_manager import FontProperties
from PIL import Image

ROOT = Path(__file__).resolve().parent
# STT | chủ đề | LaTeX | giải thích | ví dụ | nguồn
FORMULAS = r"""1|Một việc, một quyết định|\sum_j x_{ij}+u_i=1|Chọn đúng một người hoặc đánh dấu chưa giao. Cả x và u đều nhị phân.|Nam sửa lỗi thanh toán. Tổng ô chọn bằng 1, ô chưa giao bằng 0.|Ross & Soland (1975), PCTU
2|Giờ còn trống|\sum_i \hat h_{ij} x_{ij}\leq C_j|Từng người phải đủ giờ dự báo cho cả nhóm việc nhận.|Nam cần 8 giờ để sửa lỗi. Nếu còn dưới 8 giờ, phải bỏ phương án giao này.|Ross & Soland (1975)
3|Đỉnh tải và điều kiện|L\geq\sum_i\hat h_{ij}x_{ij}/C_j,\quad x_{ij}=0\ \mathrm{if}\ (i,j)\notin A|A chỉ gồm cặp đủ điều kiện dự án, kỹ năng và giờ trống. L chặn trên mọi tỷ lệ tải.|Nam dùng 8/8 giờ nên đỉnh tải bằng 1. Mai thiếu kỹ năng thanh toán nên ô tương ứng bằng 0.|toi_uu.py
4|Điểm của lịch|\min\ \sum_{ij}(\hat h_{ij}+\lambda H\hat p_{ij})x_{ij}+\mu L+M\sum_i u_i|Cộng giờ, chi phí trễ kỳ vọng, phạt tải và phạt bỏ việc. Chọn lịch hợp lệ ít điểm nhất.|Riêng cặp Nam và lỗi thanh toán đóng góp 8 + 1 × 8 × 0,125 = 9 trước phạt chung.|Elmachtoub & Grigas (2022), PCTU
5|Hồi quy Ridge|\min_{b,\beta}\sum_i(t_i-b-X_i\beta)^2+\alpha\Vert\beta\Vert_2^2|Tìm trọng số dự báo giờ. Chỉ phạt hệ số của đặc trưng, không phạt hệ số chặn b.|Với α = 1, việc cuối có dự báo 2,1561 + 1,0645 × 4 − 0,16 × 2 ≈ 6,094 giờ.|Hoerl & Kennard (1970)
6|Sai số giờ trung bình|\mathrm{MAE}=\frac{1}{n}\sum_i|t_i-\hat h_i||Lấy độ lớn từng sai lệch rồi tính trung bình theo việc.|Dự báo 4, 6, 3 giờ. Thực tế 5, 8, 3 giờ. Trung bình (1 + 2 + 0)/3 = 1 giờ.|Pedregosa và cộng sự (2011)
7|Điểm Brier|\mathrm{BS}=\frac{1}{n}\sum_i(\hat p_i-y_i)^2|Xác suất cách nhãn thật càng xa thì phạt càng lớn.|Báo trễ 0,8. Nếu trễ, điểm là (0,8 − 1)² = 0,04. Nếu đúng hạn, điểm là 0,8² = 0,64.|Brier (1950)
8|Mốc Brier|\mathbb{E}[(p-y)^2]=(p-q)^2+q(1-q)|Khi tỷ lệ trễ là q, dự báo hằng tốt nhất bằng q. Dùng tỷ lệ tập kiểm tra chỉ để tham chiếu.|Nếu q = 0,8 và p = q, điểm trung bình là 0,8 × 0,2 = 0,16.|Brier (1950), suy ra từ (4.7)
9|Nhãn trễ|y=\mathbf{1}\{D_{xong}>D_{han}\}|Nhãn chỉ bật khi hoàn thành sau hạn. Đây là đích học, không phải đầu vào.|Hạn ngày 5, xong ngày 5 thì y = 0. Xong ngày 6 thì y = 1.|dac_trung.py, tap_S.py
10|Hồ sơ trước lúc giao|r=\frac{\sum(1-y_i)}{n},\quad R=\mathrm{median}(t_i/E_i),\quad B=\sum_{i\in O} E_i|Tính r và R trên lịch sử đã xong, chỉ chia cho dự toán dương. O là các việc còn mở. Mô phỏng sinh tải B riêng.|Không làm trơn trong mô hình gốc. Thiếu lịch sử thì r = 0,5 và R = 1. Hai việc mở 3 và 4 giờ cho tải 7 giờ.|dac_trung.py
11|Trung bình các cây|\hat h(X)=\frac{1}{K}\sum_{b=1}^{K}T_b(X)|Mỗi cây cho số giờ tại lá. Rừng lấy trung bình dự báo của các cây học từ mẫu khác nhau.|Việc cuối có độ khó 4, lớn hơn 3. Ba cây cùng trả về 6 nên (6 + 6 + 6)/3 = 6 giờ.|Breiman (2001)
12|Tăng cường gradient|F_m(X)=F_{m-1}(X)+\nu h_m(X)|Cây mới sửa dự báo trước. Với sai số bình phương, cây học phần dư.|Vòng đầu cho 4 + 0,5 × 2 = 5 giờ. Vòng tiếp theo đạt 5,25 giờ, còn thiếu 0,75 giờ.|Friedman (2001)
13|Mất mát phân vị|\rho_\tau(e)=e(\tau-\mathbf{1}\{e<0\}),\quad e=t-\hat h|Phạt khác nhau khi đoán thiếu và đoán thừa. Ước lượng riêng từng mức phân vị.|Ở mức 0,9, thiếu 1 giờ bị phạt 0,9, thừa 1 giờ bị phạt 0,1. Việc cuối có phân vị 90% bằng 6 giờ.|Koenker & Bassett (1978)
14|Hồi quy logistic|\hat p=\sigma(b+X\beta),\quad\sigma(s)=1/(1+\exp(-s))|Đổi tổng điểm rủi ro thành xác suất trễ trong khoảng từ 0 đến 1.|Việc cuối có điểm xấp xỉ 0,7635 + 4 × 0,5746 − 2 × 0,8230. Xác suất khoảng 0,805.|Cox (1958)
15|Hiệu chuẩn sigmoid|\hat p'=\sigma(a\hat p+b)|Học a và b trên kỳ kiểm định có cả hai nhãn. Nếu chỉ có một nhãn, giữ nguyên xác suất.|Việc cuối chuyển từ 0,805 sang khoảng 0,540 khi a ≈ 0,531 và b ≈ −0,266. Cần dữ liệu khác để đánh giá hiệu quả.|Niculescu-Mizil & Caruana (2005)
16|Độ chính xác trung bình theo thứ hạng|\mathrm{AP}=\sum_k(R_k-R_{k-1})P_k|Xếp theo nguy cơ giảm dần. Ở mỗi ngưỡng, nhân phần tăng độ bao phủ R với tỷ lệ đúng P trong nhóm cảnh báo.|Nếu chỉ có một việc trễ và việc ấy đứng thứ hai, độ bao phủ tăng từ 0 lên 1 khi P = 1/2. AP bằng 0,5.|Davis & Goadrich (2006), scikit-learn
17|Người mới|w=\frac{n}{n+k},\quad\theta=(1-w)\theta_G+w\theta_I|Pha mức nhóm G và mức cá nhân I theo số quan sát cùng loại hợp lệ cho từng chỉ tiêu. Đang thử nghiệm, chưa đo hiệu quả.|Khi k = 10, các mức n = 0, 10 và 30 cho trọng số cá nhân lần lượt bằng 0, 1/2 và 3/4.|Bühlmann (1967), khoi_dau.py
18|Giao lần lượt|j^*=\arg\max_{j\in A_i,\ \hat h_{ij}\leq C_j-B_j^*}r_{ij}|Theo thứ tự đầu vào, trừ số giờ đã giao B* rồi chọn điểm đúng hạn riêng r cao nhất. Hết lựa chọn thì để trống.|Nam có điểm 0,9 cho việc đầu. Khi còn dưới 8 giờ, Nam không thể nhận thêm lỗi thanh toán.|toi_uu.py, VD-MINH-HOA
19|Nhánh và cận|b_N=\min_{x,u\in[0,1]} F_N,\quad b_N\geq F^*\Rightarrow\mathrm{prune}|Giữ các điều kiện của nhánh N, nới biến nhị phân để tính cận dưới. Bỏ nhánh khi cận không tốt hơn lịch hợp lệ đã biết.|Nếu cận là 40 và đã có lịch 34 điểm, không cần xét tiếp nhánh này. Đây là ví dụ logic, không phải nhật ký giải.|Land & Doig (1960), HiGHS
20|Giờ và trễ trong mô phỏng|t=\max(0{,}5,a)e^{\sigma(0{,}6Z_i+0{,}8Z_{ij})},\quad y=\mathbf{1}\{\lceil(t+B)/8\rceil>d\}|Sinh giờ cho từng cặp, làm tròn đến ba chữ số thập phân trước khi so ngày. Xem hai hàm a ở dưới.|Nếu t = 8 giờ, B = 2 giờ và hạn d = 1 ngày, cần làm tròn 10/8 lên 2 ngày. Việc này trễ.|tap_S.py, MO_TA_TAP_S.md
21|Lịch biết trước kết quả|\min_{(x,u)\in\mathcal{D}(\hat h)}\sum_{ij}(t_{ij}+\lambda H y_{ij})x_{ij}+\mu L_t+M\sum_i u_i|Dùng giờ thật cho điểm và tải phạt, nhãn thật cho phạt trễ. Ràng buộc cứng vẫn xét giờ dự báo như (4.2).|Một việc 8 giờ thực, trễ một lần, đóng góp 8 + 1 × 8 × 1 = 16 trước phạt chung.|toi_uu.py
22|Khoảng tin cậy ghép cặp|\mathrm{CI}_{95\%}=[Q_{0{,}025}(\Delta^*),Q_{0{,}975}(\Delta^*)]|Rút lại cùng chỉ số cho hai cách rồi tính lại chênh lệch. Lấy mẫu theo đợt cho lịch, theo đơn vị quan sát của từng bảng cho dự báo.|Với 26 đợt, mỗi lần rút 26 đợt có hoàn lại. Lấy hai phân vị 2,5% và 97,5% của 1.000 chênh lệch.|Efron & Tibshirani (1993)
23|Khoảng cách tới lịch biết trước|\mathrm{Gap}=100\,(F_{\mathrm{PCTU}}-F_{\mathrm{ref}})/F_{\mathrm{ref}}|Chấm cả hai lịch bằng kết quả thật trong mô phỏng, chỉ chia khi mốc dương. Đại lượng này khác cận của bộ giải.|Nếu lịch có điểm 110 và mốc bằng 100 thì chênh (110 − 100)/100 = 10%. Đây là phép tính minh họa.|toi_uu.py""".replace(r'|t_i-\hat h_i||', r'\vert t_i-\hat h_i\vert|')
REFS = """Hoerl, A. E. & Kennard, R. W. (1970). Ridge regression: Biased estimation for nonorthogonal problems. Technometrics, 12(1), 55–67. DOI 10.1080/00401706.1970.10488634
Breiman, L. (2001). Random forests. Machine Learning, 45(1), 5–32. DOI 10.1023/A:1010933404324
Friedman, J. H. (2001). Greedy function approximation: A gradient boosting machine. Annals of Statistics, 29(5), 1189–1232. DOI 10.1214/aos/1013203451
Koenker, R. & Bassett, G. Jr. (1978). Regression quantiles. Econometrica, 46(1), 33–50. DOI 10.2307/1913643
Cox, D. R. (1958). The regression analysis of binary sequences. Journal of the Royal Statistical Society, Series B, 20(2), 215–232. DOI 10.1111/j.2517-6161.1958.tb00292.x
Niculescu-Mizil, A. & Caruana, R. (2005). Predicting good probabilities with supervised learning. Proceedings of ICML 2005, 625–632. DOI 10.1145/1102351.1102430
Brier, G. W. (1950). Verification of forecasts expressed in terms of probability. Monthly Weather Review, 78(1), 1–3. DOI 10.1175/1520-0493(1950)078<0001:VOFEIT>2.0.CO;2
Davis, J. & Goadrich, M. (2006). The relationship between Precision-Recall and ROC curves. Proceedings of ICML 2006, 233–240. DOI 10.1145/1143844.1143874
Pedregosa, F. và cộng sự (2011). Scikit-learn: Machine learning in Python. Journal of Machine Learning Research, 12, 2825–2830. Mã bài pedregosa11a.
Bühlmann, H. (1967). Experience rating and credibility. ASTIN Bulletin, 4(3), 199–207. DOI 10.1017/S0515036100008989
Ross, G. T. & Soland, R. M. (1975). A branch and bound algorithm for the generalized assignment problem. Mathematical Programming, 8(1), 91–103. DOI 10.1007/BF01580430
Elmachtoub, A. N. & Grigas, P. (2022). Smart “Predict, then Optimize”. Management Science, 68(1), 9–26. DOI 10.1287/mnsc.2020.3922
Land, A. H. & Doig, A. G. (1960). An automatic method of solving discrete programming problems. Econometrica, 28(3), 497–520. DOI 10.2307/1910129
Efron, B. & Tibshirani, R. J. (1993). An Introduction to the Bootstrap. Chapman & Hall. Bản in bìa mềm 1994, ISBN 9780412042317, DOI 10.1201/9780429246593
Jørgensen, M. (2004). A review of studies on expert estimation of software development effort. Journal of Systems and Software, 70(1–2), 37–60. DOI 10.1016/S0164-1212(02)00156-5
Jones, D. M. & Cullum, S. (2019). A conversation around the analysis of the SiP effort estimation dataset. arXiv, tr. 3–9. DOI 10.48550/arXiv.1901.01621
Cullum, S. & Software in Partnership Limited (2019). SiP Task Effort Estimation. CC BY-NC-ND 4.0. Kho Derek-Jones/SiP_dataset, phiên bản fed32c65e974bdcabd417c695508fed05f93c215. DOI trên dẫn đến bài mô tả dữ liệu.""".splitlines()
rows = [line.split('|') for line in FORMULAS.splitlines()]
MATH = {'4.'+n:f for n,title,f,note,demo,source in rows}

def math_picture(p, tex):
    buf=BytesIO()
    math_to_image('$'+tex+'$',buf,prop=FontProperties(size=13,math_fontfamily='stix'),dpi=330,format='png',color='#113E54')
    buf.seek(0)
    w,h=Image.open(buf).size
    buf.seek(0)
    pic=p.add_run().add_picture(buf,width=Pt(min(w*72/330,408)))
    pic._inline.docPr.set('descr',tex)
    return pic

def para(d,text='',size=11,bold=False,color='203846',before=0,after=3):
    p=d.add_paragraph()
    p.alignment=0
    fmt=p.paragraph_format
    fmt.first_line_indent=Cm(0);fmt.left_indent=Cm(0)
    fmt.line_spacing=1.07; fmt.space_before=Pt(before);fmt.space_after=Pt(after)
    fmt.keep_together=True
    if text:
        r=p.add_run(text)
        r.font.name='Times New Roman';r.font.size=Pt(size);r.font.color.rgb=RGBColor.from_string(color);r.bold=bold
    return p

def page(d,title):
    p=para(d,title,17,True,'12425C',0,10)
    p.paragraph_format.page_break_before=True
    p.paragraph_format.keep_with_next=True
    tag=OxmlElement('w:outlineLvl');tag.set(qn('w:val'),'1');p._p.get_or_add_pPr().append(tag)

def sub(d,s):
    p=para(d,s,12,True,'066963',6,3)
    p.paragraph_format.keep_with_next=True

def append_reference(doc,report=False):
    d=doc
    page(d,'Thuật ngữ và ký hiệu của PCTU')
    if report:
        sub(d,'Tên dùng trong video và mã dùng khi tái lập')
        for s in ['S1, S2 (tập)    Mô phỏng A (ổn định) và Mô phỏng B (biến động).',
                  'S3, S4    Giao lần lượt và PCTU – xếp cả đợt.',
                  'S5    Lịch tốt nhất có thể (biết trước kết quả), với cùng điều kiện cứng.',
                  'B1 (giờ)    Dự toán của trưởng nhóm. B1 trong bài toán trễ là logistic.',
                  'M3    Cây tăng cường dự báo khoảng. Mức trung vị dùng để dự báo điểm.',
                  'Phương pháp C    Cách tính cho người mới, đang thử nghiệm.']:para(d,s)
    sub(d,'Đơn vị và quy ước')
    for s in ['i là việc và j là người. Biến xᵢⱼ bằng 1 khi giao việc, uᵢ bằng 1 khi để trống.',
              'ĥ và p̂ là giờ dự báo và xác suất trễ. Chương 4 viết gọn thành h và p. Ký hiệu t chỉ giờ thực, y là nhãn trễ, E là dự toán tính theo giờ.',
              'Cⱼ là số giờ còn trống. L là tỷ lệ tải lớn nhất, ký hiệu z trong chương 4. Tải 1 nghĩa là dùng hết công suất. B là số giờ tồn, khác với L.',
              'λ = 1 là hệ số trễ. H = 8 giờ quy đổi mỗi lần trễ. μ = 10 giờ cho mỗi đơn vị tải. M = 10.000 giờ quy đổi cho một việc chưa giao, ký hiệu P trong chương 4.',
              'k = 10 là số quan sát tương đương khi pha dữ liệu nhóm. Đây là thiết lập thử nghiệm. Trọng số và công suất được khảo sát riêng trong BANG-05.']:para(d,s)
    sub(d,'Đầu vào trước lúc giao')
    para(d,'Sáu thông tin về việc gồm loại, giai đoạn, độ khó, số việc con, dự toán và ngày tới hạn. Tám thông tin về người gồm khối, cấp, kỹ năng, kinh nghiệm cùng loại, tỷ lệ đúng hạn, tỷ số giờ, số việc tồn và tải giờ.')
    para(d,'Hai rừng dùng khi xếp lịch bỏ khối và giai đoạn, thêm số việc đã xong. Điểm xếp hạng riêng của cách giao lần lượt dùng số việc tồn, tỷ lệ đúng hạn, kinh nghiệm cùng loại và số việc đã xong.')
    sub(d,'Cách đọc các ví dụ')
    para(d,'Các phép tính nhỏ minh họa cách dùng công thức. Hai bộ ví dụ nằm trong VD-THUAT-TOAN và VD-MINH-HOA. Các con số giả định về ngày, thước đo, cận và khoảng cách chỉ để giải thích phép tính.')
    for start,end,title in [(1,4,'Chọn người và chấm lịch'),(5,8,'Học trọng số và chấm dự báo'),(9,12,'Lịch sử và dự báo bằng cây'),(13,16,'Phân vị và nguy cơ trễ'),(17,19,'Người mới và cách tìm lịch'),(20,20,'Hai cơ chế mô phỏng'),(21,23,'Mốc so sánh và độ bất định')]:
        page(d,'Công thức 4.%d–4.%d   •   %s'%(start,end,title) if end!=start else 'Công thức 4.20   •   Hai cơ chế mô phỏng')
        for n,topic,tex,note,demo,source in rows[start-1:end]:
            sub(d,'(4.'+n+')   '+topic)
            math_picture(para(d),tex)
            para(d,note)
            para(d,'Minh họa   '+demo,11,False,'145D68')
            para(d,'Nguồn   '+source,10,False,'516671',0,6)
        if start==17:
            sub(d,'Bộ giải thực tế')
            para(d,'SciPy gọi HiGHS qua hàm milp. Thời hạn chuẩn là 60 giây. Trước khi lọc điều kiện, 24 việc và 12 người cho 13²⁴ lựa chọn nếu tính cả để trống. Cận được cập nhật trong quá trình giải.')
        if start==20:
            sub(d,'Mô phỏng A · Độ phân tán cố định')
            math_picture(para(d),r'a_A=0{,}76E+0{,}95c+3(1-m)+0{,}14B-0{,}7\ell-1{,}2v')
            para(d,'Đặt σ = 0,18. Độ khó c, kỹ năng m, cấp ℓ và mức kinh nghiệm v ảnh hưởng đến số giờ. Lấy số việc cùng loại đã xong, chặn ở 20 rồi chia 20 để được v.')
            sub(d,'Mô phỏng B · Độ phân tán tăng theo độ khó')
            math_picture(para(d),r'a_B=a_A+0{,}55c^2(1-m)+0{,}28B\,\mathbf{1}\{c>2\}-1{,}5v\ell')
            para(d,'Đặt σ = 0,09 + 0,065c. Khi c = 4, σ bằng 0,35. Việc khó làm tăng tác động của kỹ năng và tải tồn. Cả hai kịch bản dùng dự toán làm tròn đến hai chữ số thập phân.')
            sub(d,'Nguồn biến động và giới hạn')
            para(d,'Zᵢ là nhiễu chuẩn chung cho một việc. Zᵢⱼ là nhiễu chuẩn riêng của một cặp. Hai nguồn độc lập. B bằng số việc tồn nhân với số giờ rút trong khoảng từ 2 đến 4. Công suất bằng 40 giờ trừ giờ nghỉ và tải tồn.')
            para(d,'Nhãn trễ không cộng ảnh hưởng qua lại giữa những việc mới cùng đợt. Biết kết quả của từng lựa chọn là đặc quyền của mô phỏng. Kết quả chỉ áp dụng trong các giả định này.')
        if start==21:
            sub(d,'Cách đối chiếu')
            para(d,'Phân biệt chênh lệch của từng thước đo với khoảng cách theo điểm toàn lịch. Khoảng tin cậy không chứa 0 là bằng chứng cho hướng chênh trong phép so sánh đó. Nhãn kết luận theo từng bảng còn xét thiết kế và các phép so sánh liên quan.')
    for start,end,title in [(0,9,'Dự báo và đánh giá'),(9,len(REFS),'Phân công, kiểm chứng và dữ liệu')]:
        page(d,'Tài liệu tham khảo   •   '+title)
        for i,cite in enumerate(REFS[start:end],start+1):
            para(d,str(i).zfill(2)+'    '+cite,11.5,False,'243D4A',3,8)

if __name__=='__main__':
    d=Document(ROOT/'BAO_CAO_NGHIEN_CUU_PCTU.docx')
    append_reference(d,report=True)
    d.save(ROOT/'BAO_CAO_NGHIEN_CUU_PCTU_v2.docx')


