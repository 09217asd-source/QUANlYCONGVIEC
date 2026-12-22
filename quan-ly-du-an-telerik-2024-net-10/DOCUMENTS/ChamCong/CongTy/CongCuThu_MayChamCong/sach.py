import subprocess,re,os
R='/Users/hidayapplestore/rose/quan-ly-du-an/'; T='/private/tmp/claude-501/s/550490650393/scratchpad/sach/'
P='PROJECTBASE/'
def head(f): return subprocess.run(['git','-C',R,'show','HEAD:'+P+f],capture_output=True,check=True).stdout
def w(f,b): open(T+P+f,'wb').write(b)
def rd(f): return open(T+P+f,'rb').read()
V='FE/Views/DuAn/QuanLyCongViec/'
for f in ['CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs','CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs','CORE/MODELS/DUAN/QUANLYCONGVIEC/Requests/PostQuanLyCongViecRequest.cs','CORE/MODELS/DUAN/QUANLICONGVIEC_CHITIET/Requests/PostQuanLiCongViec_ChiTietRequest.cs','BE/Controllers/DUAN/QcvViTriDuyetController.cs','FE/Constants/URL_API.cs','FE/Controllers/DUAN/QuanLyCongViecController.cs','FE/Controllers/DUAN/QuanLyCongViecController.ViTriDuyet.cs',V+'PopupDetailKeHoach.cshtml',V+'ListChiTietCongViec.cshtml','FE/wwwroot/js/sb-qlcv-viecon-nhanh.js','FE/wwwroot/css/views/DuAn/QuanLyCongViec/ListChiTietCongViec.css',
 'FE/wwwroot/css/sb-khung.css','FE/wwwroot/js/sb-ai.js','FE/Views/Shared/Components/LeftMenu/Default.cshtml','FE/Views/Shared/Components/LeftMenu/LeftMenuViewComponent.cs']: w(f,head(f))
for f in ['FE/wwwroot/js/sb-qlcv-antoan.js','FE/Controllers/HomeController.TimToanCuc.cs','BE/Controllers/HETHONG/CauHinhHeThongController.TimToanCuc.cs']: os.remove(T+P+f)
# tệp trộn: lấy HEAD rồi áp lại đúng các khối đã xong của phiên khác
def giu(f,chon):
    d=subprocess.run(['git','-C',R,'diff','-U3','HEAD','--',P+f],capture_output=True,check=True).stdout
    d0=subprocess.run(['git','-C',R,'diff','-U0','HEAD','--',P+f],capture_output=True,check=True).stdout
    m=re.split(rb'(?m)^(?=@@ )',d0); ks=[h for h in m[1:] if chon(h.decode('utf8','replace'))]
    w(f,head(f)); 
    if ks:
        p=subprocess.run(['patch','--no-backup-if-mismatch','-p1','-d',T],input=m[0]+b''.join(ks),capture_output=True); print(f,'khoi giu',len(ks),'/',len(m)-1,p.stdout.decode()[-200:],p.returncode)
giu(V+'PopupDetail.cshtml',lambda h:'qlcvCanhBao' in h)
giu('FE/wwwroot/js/sb-khung.js',lambda h:('dự báo khối lượng' in h) or ('?tab=tg' in h and 'diemLenh' not in h and 'DUOC[m[0]]' not in h))
giu('FE/Views/Shared/Components/Header/Default.cshtml',lambda h:'sbTomTatNguoi' in h)
f='FE/wwwroot/js/sb-chamnhanh.js'; print(re.findall(rb'.{50}congKhaiHomNay.{260}',rd(f)))
