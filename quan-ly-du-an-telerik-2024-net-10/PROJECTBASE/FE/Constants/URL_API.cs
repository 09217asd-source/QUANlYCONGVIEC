namespace FE.Constants
{
    public class URL_API
    {
        public const string QUYTRINHDONGVIEC_DUKIEN = "quytrinhdongviec/du-kien";
        public const string QUYTRINHDONG_GETLIST = "quytrinhdong/get-list";
        public const string QUYTRINHDONG_GETNGUOI = "quytrinhdong/get-nguoi";
        public const string QUYTRINHDONG_INSERT = "quytrinhdong/insert";
        public const string QUYTRINHDONG_THU = "quytrinhdong/chay-thu";
        public const string QUYTRINHDONG_GUI = "quytrinhdong/gui";
        public const string QUYTRINHDONG_DUYET = "quytrinhdong/duyet";
        public const string QUYTRINHDONG_TRA = "quytrinhdong/tra";
        public const string QUYTRINHDONGVIEC_CHITIET = "quytrinhdongviec/chi-tiet";
        public const string QUYTRINHDONGVIEC_DANHSACH = "quytrinhdongviec/danh-sach";
        public const string QUYTRINHDONGVIEC_XULY = "quytrinhdongviec/xu-ly";
        #region BASE
        public const string UPLOADFILE = "uploadfile";
        public const string UPLOADFILE_REMOVE = "uploadfile/remove";
        public const string UPLOADFILE_XEMPDF = "uploadfile/xem-pdf";
        public const string PING = "ping";
        // 06/12/2026: bỏ license cũ (getcoderegister / GetRegisterInfo / SetLicense) — bản quyền kiểm qua Google Apps Script (BanQuyenMiddleware)
        #endregion

        #region HETHONG
        //TAIKHOAN
        public const string TAIKHOAN_LOGIN = "taikhoan/login";
        public const string TAIKHOAN_ISTRUONGPHONG = "taikhoan/is-truongphong";
        public const string TAIKHOAN_GETLISTPAGING = "taikhoan/get-list-paging";
        public const string TAIKHOAN_GETBYID = "taikhoan/get-by-id";
        public const string TAIKHOAN_GETPHONGBANBYID = "taikhoan/get-phong-ban-by-id";
        public const string TAIKHOAN_GETBYPOST = "taikhoan/get-by-post";
        public const string TAIKHOAN_GETBYUSERNAME = "taikhoan/get-by-username";
        public const string TAIKHOAN_GETINFO = "taikhoan/get-info";
        public const string TAIKHOAN_GETINFOUSER = "taikhoan/get-info-user";
        public const string TAIKHOAN_INSERT = "taikhoan/insert";
        public const string TAIKHOAN_UPDATE = "taikhoan/update";
        public const string TAIKHOAN_UPDATEINFO = "taikhoan/capnhat-info";
        public const string TAIKHOAN_DELETE = "taikhoan/delete";
        public const string TAIKHOAN_DELETELIST = "taikhoan/delete-list";
        public const string TAIKHOAN_CHANGEPASSWORD = "taikhoan/change-password";
        // Quản trị tài khoản — TaiKhoan/Index (08/12/2026)
        public const string TAIKHOAN_RESET_MATKHAU_ADMIN = "taikhoan/reset-matkhau-admin";
        public const string TAIKHOAN_XEM_MATKHAU_TAM = "taikhoan/xem-matkhau-tam";
        public const string TAIKHOAN_CEO_RESET_MATKHAU_ADMIN = "taikhoan/ceo-reset-matkhau-admin";   // 10/12/2026 ceo đặt lại mật khẩu admin
        public const string TAIKHOAN_CEO_XEM_MATKHAU_ADMIN = "taikhoan/ceo-xem-matkhau-admin";
        public const string TAIKHOAN_KHOA_MO = "taikhoan/khoa-mo";
        public const string TAIKHOAN_GIAODIEN_LUU = "taikhoan/giaodien-luu";   // 11/12/2026 giao diện từng tài khoản
        public const string TAIKHOAN_GIAODIEN_DS = "taikhoan/giaodien-ds";
        public const string TAIKHOAN_NGUOIQUANLY_DS = "taikhoan/nguoiquanly-ds";   // 11/12/2026 nút 👤+ hiện avatar người quản lý
        public const string TAIKHOAN_KHOA_THEO_NGHI = "taikhoan/khoa-theo-nghi";
        public const string TAIKHOAN_DONGBO_TU_NS = "taikhoan/dongbo-tu-ns";
        public const string TAIKHOAN_RASOAT_TRUNG = "taikhoan/ra-soat-trung";
        public const string TAIKHOAN_GANLAI_NS_GOIY = "taikhoan/ganlai-ns-goiy";
        public const string TAIKHOAN_GANLAI_NS = "taikhoan/ganlai-ns";
        public const string TAIKHOAN_GETLISTMENU = "taikhoan/get-list-menu";
        public const string TAIKHOAN_GETPHANQUYEN = "taikhoan/get-phan-quyen";
        // Đa đơn vị
        public const string TAIKHOAN_GETDONVICUATOI = "taikhoan/get-don-vi-cua-toi";
        public const string TAIKHOAN_CHUYENDONVI = "taikhoan/chuyen-don-vi";
        public const string TAIKHOAN_GETDONVITAIKHOAN = "taikhoan/get-don-vi-tai-khoan";
        public const string TAIKHOAN_LUUDONVITAIKHOAN = "taikhoan/luu-don-vi-tai-khoan";
        public const string TAIKHOAN_GETLISTNHATKY = "taikhoan/get-list-nhatky";
        public const string TAIKHOAN_GETLISTNHATKYTRUYCAP = "taikhoan/get-list-nhatky-truycap";
        public const string TAIKHOAN_GETLISTNHATKYTHAOTAC = "taikhoan/get-list-nhatky-thaotac";
        public const string TAIKHOAN_GETALLFORCOMBOBOX = "taikhoan/get-all-combobox";
        public const string TAIKHOAN_GETALLFORCOMBOBOXWITHCANHAN = "taikhoan/get-all-combobox-canhan";
        public const string TAIKHOAN_GETALLFORCOMBOBOXDONVI = "taikhoan/get-all-combobox-donvi";
        public const string TAIKHOAN_GETALLFORCOMBOBOXTRANGTHAI = "taikhoan/get-all-combobox-trang-thai";
        public const string TAIKHOAN_GETALLFORCOMBOBOXCONGVIEC = "taikhoan/get-all-combobox-congviec";
        public const string TAIKHOAN_GETCOMBOBOXNGUOIQUANLY = "taikhoan/get-combo-box-nguoi-quan-ly";
        public const string TAIKHOAN_GETLISTPAGING_QUANLY = "taikhoan/get-list-paging-quan-ly";

        public const string TAIKHOAN_GETCOMBOBOXNGUOITHUCHIEN = "taikhoan/get-combo-box-nguoi-thuc-hien";
        public const string TAIKHOAN_GETCOMBOBOXSINHNHAT = "taikhoan/get-combo-box-sinh-nhat";
        public const string TAIKHOAN_UPDATECHUKY = "taikhoan/capnhat-chuky";
        public const string TAIKHOAN_GETALLBYPHONGBANID = "taikhoan/get-all-by-phong-ban-id";
        public const string TAIKHOAN_GETALLCOMBOBOX_HOTEN = "taikhoan/get-all-combobox-hoten";
        public const string TAIKHOAN_GETALLCOMBOBOX_NGUOICHUTRI = "taikhoan/get-combobox-nguoi-chu-tri";
        public const string TAIKHOAN_GETALLFORCOMBOBOXFROMDATE = "taikhoan/get-all-combobox-from-date";
        public const string TAIKHOAN_GETALLFORCOMBOBOXFROMDATEPHONGBANCONGVIEC = "taikhoan/get-all-combobox-from-date-phong-ban-cong-viec";
        public const string TAIKHOAN_GETALLCOMBOBOX_CHUDAUTU = "taikhoan/get-all-for-combobox-chu-dau-tu";
        public const string TAIKHOAN_GETLISTTAIKHOANFROMDATE = "taikhoan/get-list-taikhoan-fromdate-cv";
        public const string TAIKHOAN_GETLISTTAIKHOAN = "taikhoan/get-list-taikhoan";


        public const string TAIKHOAN_GetTaiKhoanNguoiThucHienFromDuAn = "taikhoan/get-taiKhoan-nguoithuchien-from-duan";
        public const string TAIKHOAN_GetTaiKhoanNguoiKiemTraFromDuAn = "taikhoan/get-taiKhoan-nguoikiemtra-from-duan";
        public const string TAIKHOAN_GetTaiKhoanAssignToFromDuAn = "taikhoan/get-taiKhoan-assignto-from-duan";

        public const string TAIKHOAN_GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn = "taikhoan/get-taikhoan-nguoikiemtra-taomoi-from-duan";
        public const string TAIKHOAN_GetTaiKhoanNguoiThucHienTaoMoiFromDuAn = "taikhoan/get-taikhoan-nguoithuchien-taomoi-from-duan";

        public const string TAIKHOAN_CAPNHATUYQUYENQUANLY = "taikhoan/cap-nhat-uy-quyen-quan-ly";
        public const string TAIKHOAN_DELETEUYQUYENQUANLY = "taikhoan/delete-uy-quyen-quan-ly";
        public const string TAIKHOAN_DANHSACHTAIKHOANUYQUYENQUANLY = "taikhoan/danh-sach-tai-khoan-uy-quyen-quan-ly";
        public const string TAIKHOAN_GETALLFORCOMBOBOXINSERTUQ = "taikhoan/get-all-combobox-insert-uq";

        public const string TAIKHOAN_GetTaiKhoanNguoiKiemTraFromChiTietCongViec = "taikhoan/Get-TaiKhoan-NguoiKiemTra-From-ChiTietCongViec";
        public const string TAIKHOAN_GETLANHDAOBYUSERNAME = "taikhoan/get-lanh-dao-by-username";
        public const string TAIKHOAN_ONLINEHEARTBEAT = "taikhoan/online-heartbeat";
        public const string TAIKHOAN_ONLINEROIDI = "taikhoan/online-roi-di";
        public const string TAIKHOAN_ONLINETHONGKE = "taikhoan/online-thong-ke";

        //VAITRO
        public const string VAITRO_GETLISTPAGING = "vaitro/get-list-paging";
        public const string VAITRO_GETBYID = "vaitro/get-by-id";
        public const string VAITRO_GETBYPOST = "vaitro/get-by-post";
        public const string VAITRO_INSERT = "vaitro/insert";
        public const string VAITRO_UPDATE = "vaitro/update";
        public const string VAITRO_DELETELIST = "vaitro/delete-list";
        public const string VAITRO_GETALLCOMBOBOX = "vaitro/get-all-combobox";
        public const string VAITRO_GETLISTPHANQUYEN = "vaitro/get-list-phan-quyen";
        public const string VAITRO_POSTPHANQUYEN = "vaitro/post-phan-quyen";
        public const string VAITRO_INSERTCOPY = "vaitro/insert-copy";
        //MENU
        public const string MENU_GETLISTPAGING = "menu/get-list-paging";
        public const string MENU_GETALL = "menu/get-all";
        public const string MENU_GETBYID = "menu/get-by-id";
        public const string MENU_GETBYPOST = "menu/get-by-post";
        public const string MENU_INSERT = "menu/insert";
        public const string MENU_UPDATE = "menu/update";
        //NHOMQUYEN
        public const string NHOMQUYEN_GETLIST = "nhomquyen/get-list";
        public const string NHOMQUYEN_GETALL = "nhomquyen/get-all";
        public const string NHOMQUYEN_GETBYID = "nhomquyen/get-by-id";
        public const string NHOMQUYEN_GETBYPOST = "nhomquyen/get-by-post";
        public const string NHOMQUYEN_INSERT = "nhomquyen/insert";
        public const string NHOMQUYEN_UPDATE = "nhomquyen/update";
        public const string NHOMQUYEN_GETALLCOMBOBOX = "nhomquyen/get-all-combobox";
        public const string NHOMQUYEN_GETALLPARENTCOMBOBOX = "nhomquyen/get-all-parent-combobox";
        //CAUHINHHETHONG
        public const string CAUHINHHETHONG_GETBYPOST = "cauhinhhethong/get-by-post";
        public const string CAUHINHHETHONG_UPDATE = "cauhinhhethong/update";
        // Tài liệu hướng dẫn sử dụng (lưu trên DB)
        public const string HUONGDAN_GETLIST = "cauhinhhethong/huongdan-get-list";
        public const string HUONGDAN_GETBYMA = "cauhinhhethong/huongdan-get-by-ma";
        public const string HUONGDAN_SAVE = "cauhinhhethong/huongdan-save";
        public const string HUONGDAN_DELETE = "cauhinhhethong/huongdan-delete";
        public const string HUONGDAN_KHOIPHUC = "cauhinhhethong/huongdan-khoi-phuc";
        public const string HUONGDAN_PHIENBAN = "cauhinhhethong/huongdan-phien-ban";
        //CAIDATBAOMAT
        public const string CAIDATBAOMAT_GETSESSIONTIME = "caidatbaomat/get-session-time";
        public const string CAIDATBAOMAT_GETBYPOST = "caidatbaomat/get-by-post";
        public const string CAIDATBAOMAT_UPDATE = "caidatbaomat/update";
        public const string BLOCKIP_GETLIST = "caidatbaomat/get-list-blockip";
        public const string BLOCKIP_POST = "caidatbaomat/update-blockip";
        //EMAIL
        public const string EMAIL_GET = "email/get";
        public const string EMAIL_UPDATE = "email/update";
        public const string EMAIL_POSTLAYLAIMATKHAU = "email/post-lay-lai-mat-khau";

        //THONGBAO
        public const string THONGBAO_GETLISTPAGING = "thongbao/get-list-paging";
        public const string THONGBAO_CANHBAOVIEC = "thongbao/canh-bao-viec";
        public const string THONGBAO_NGAYLE = "thongbao/ngay-le";
        public const string THONGBAO_TONGKETVIEC = "thongbao/tong-ket-viec";
        public const string THONGBAO_NHACCUATOI = "thongbao/nhac-cua-toi";
        public const string THONGBAO_BANGTIN = "thongbao/bang-tin";
        public const string THONGBAO_DOITUONGNHAN = "thongbao/doi-tuong-nhan";
        public const string THONGBAO_GUITINNHAN = "thongbao/gui-tin-nhan";
        public const string THONGBAO_CANXEM = "thongbao/can-xem";
        public const string THONGBAO_TRUYCAP = "thongbao/truy-cap";
        public const string THONGBAO_NHACLICHSU = "thongbao/nhac-lich-su";
        public const string THONGBAO_GUINHAC = "thongbao/gui-nhac";
        public const string THONGBAO_GHICHU = "thongbao/ghi-chu";
        public const string THONGBAO_LUUGHICHU = "thongbao/luu-ghi-chu";
        public const string THONGBAO_XOAGHICHU = "thongbao/xoa-ghi-chu";
        public const string THONGBAO_HENGHICHU = "thongbao/hen-ghi-chu";
        public const string THONGBAO_THUGHICHU = "thongbao/thu-ghi-chu";
        public const string THONGBAO_GMAILCUATOI = "thongbao/gmail-cua-toi";
        public const string THONGBAO_CHIASELICH = "thongbao/chia-se-lich";
        public const string THONGBAO_LUUCHIASELICH = "thongbao/luu-chia-se-lich";
        public const string THONGBAO_DRIVECUATOI = "thongbao/drive-cua-toi";
        public const string THONGBAO_LUUDRIVE = "thongbao/luu-drive";
        public const string THONGBAO_CHAT = "thongbao/chat";
        public const string THONGBAO_LICHLAMVIEC = "thongbao/lich-lam-viec";
        public const string THONGBAO_KETNOILICH = "thongbao/ket-noi-lich";
        public const string THONGBAO_XULYNHAC = "thongbao/xu-ly-nhac";
        public const string THONGBAO_NHACTAICHINH = "thongbao/nhac-tai-chinh";
        public const string THONGBAO_GETBYID = "thongbao/get-by-id";
        public const string THONGBAO_GETBYPOST = "thongbao/get-by-post";
        public const string THONGBAO_INSERT = "thongbao/insert";
        public const string THONGBAO_UPDATE = "thongbao/update";
        public const string THONGBAO_DELETELIST = "thongbao/delete-list";
        public const string THONGBAO_GETALLCOMBOBOX = "thongbao/get-all-combobox";
        public const string THONGBAO_GETLISTPHANQUYEN = "thongbao/get-list-phan-quyen";
        public const string THONGBAO_POSTPHANQUYEN = "thongbao/post-phan-quyen";
        public const string THONGBAO_SOLUONGTHONGBAOCHUAXEM = "thongbao/get-so-luong-thong-bao";

        #endregion

        #region QUANLYBANHANG
        //PHIEU NHAP
        public const string PHIEUNHAP_GETALLFORCOMBOBOX = "phieunhap/get-all-combobox";
        public const string PHIEUNHAP_GETLIST = "phieunhap/get-list";
        public const string PHIEUNHAP_GETBYID = "phieunhap/get-by-id";
        public const string PHIEUNHAP_GETBYPOST = "phieunhap/get-by-post";
        public const string PHIEUNHAP_INSERT = "phieunhap/insert";
        public const string PHIEUNHAP_UPDATE = "phieunhap/update";
        public const string PHIEUNHAP_DELETE = "phieunhap/delete";
        public const string PHIEUNHAP_DELETELIST = "phieunhap/delete-list";
        public const string PHIEUNHAP_GETGIAVON = "phieunhap/get-gia-von";
        //BAN HANG
        public const string BANHANG_GETALLFORCOMBOBOX = "banhang/get-all-combobox";
        public const string BANHANG_GETLIST = "banhang/get-list";
        public const string BANHANG_GETBYID = "banhang/get-by-id";
        public const string BANHANG_GETBYPOST = "banhang/get-by-post";
        public const string BANHANG_INSERT = "banhang/insert";
        public const string BANHANG_UPDATE = "banhang/update";
        public const string BANHANG_DELETE = "banhang/delete";
        public const string BANHANG_DELETELIST = "banhang/delete-list";

        #endregion

        #region DANHMUC
        //DONVIhttps://localhost:7294/TrangThaiCongViec/Index#
        public const string DONVI_GETALLFORCOMBOBOX = "donvi/get-all-combobox";
        public const string DONVI_GETLIST = "donvi/get-list";
        public const string DONVI_GETBYID = "donvi/get-by-id";
        public const string DONVI_GETBYPOST = "donvi/get-by-post";
        public const string DONVI_INSERT = "donvi/insert";
        public const string DONVI_UPDATE = "donvi/update";
        public const string DONVI_DELETE = "donvi/delete";
        public const string DONVI_DELETELIST = "donvi/delete-list";
        public const string DONVI_GETALLFORCOMBOBOX_QUANLY = "donvi/get-all-combobox-quan-ly";

        //HANG HOA
        public const string HANGHOA_GETALLFORCOMBOBOX = "hanghoa/get-all-combobox";
        public const string HANGHOA_GETLIST = "hanghoa/get-list";
        public const string HANGHOA_GETBYID = "hanghoa/get-by-id";
        public const string HANGHOA_GETBYPOST = "hanghoa/get-by-post";
        public const string HANGHOA_INSERT = "hanghoa/insert";
        public const string HANGHOA_UPDATE = "hanghoa/update";
        public const string HANGHOA_DELETE = "hanghoa/delete";
        public const string HANGHOA_DELETELIST = "hanghoa/delete-list";
        //PHONGBAN
        public const string PHONGBAN_GETALLFORCOMBOBOX = "phongban/get-all-combobox";
        public const string PHONGBAN_GETALLFORCOMBOBOX_GROUPDONVI = "phongban/get-all-combobox-group-donvi";
        public const string PHONGBAN_GETALLFORCOMBOBOX_DONVI = "phongban/get-all-combobox-donvi";
        public const string PHONGBAN_GETALLFORCOMBOBOX_CANHAN = "phongban/get-all-combobox-canhan";
        public const string PHONGBAN_GETLIST = "phongban/get-list";
        public const string PHONGBAN_GETBYID = "phongban/get-by-id";
        public const string PHONGBAN_GETBYPOST = "phongban/get-by-post";
        public const string PHONGBAN_INSERT = "phongban/insert";
        public const string PHONGBAN_UPDATE = "phongban/update";
        public const string PHONGBAN_DELETE = "phongban/delete";
        public const string PHONGBAN_DELETELIST = "phongban/delete-list";
        public const string PHONGBAN_RANGBUOC = "phongban/rang-buoc";      // 03/12/2026
        public const string PHONGBAN_LICHSU = "phongban/lich-su";
        public const string PHONGBAN_PHUCHOI = "phongban/phuc-hoi";
        public const string PHONGBAN_PHUCHOI_LS = "phongban/phuc-hoi-ls";
        public const string PHONGBAN_GETLISTPHONGBANFROMDATECV = "phongban/get-list-phongban-from-date-cv";
        public const string PHONGBAN_GETLISTPHONGBAN = "phongban/get-list-phongban";
        public const string PHONGBAN_GETALLFORCOMBOBOX_QUANLY = "phongban/get-all-combobox-quan-ly";

        //TINHTHANH
        public const string DM_TinhThanh_GETLISTPAGING = "TinhThanh/get-list-paging";
        public const string DM_TinhThanh_GETBYID = "TinhThanh/get-by-id";
        public const string DM_TinhThanh_GETBYPOST = "TinhThanh/get-by-post";
        public const string DM_TinhThanh_INSERT = "TinhThanh/insert";
        public const string DM_TinhThanh_UPDATE = "TinhThanh/update";
        public const string DM_TinhThanh_DELETELIST = "TinhThanh/delete-list";
        public const string DM_TinhThanh_GETALLCOMBOBOX = "TinhThanh/get-all-combobox";

        //QUANHUYEN
        public const string DM_QuanHuyen_GETLISTPAGING = "QuanHuyen/get-list-paging";
        public const string DM_QuanHuyen_GETBYID = "QuanHuyen/get-by-id";
        public const string DM_QuanHuyen_GETBYPOST = "QuanHuyen/get-by-post";
        public const string DM_QuanHuyen_INSERT = "QuanHuyen/insert";
        public const string DM_QuanHuyen_UPDATE = "QuanHuyen/update";
        public const string DM_QuanHuyen_DELETELIST = "QuanHuyen/delete-list";
        public const string DM_QuanHuyen_GETALLCOMBOBOX = "QuanHuyen/get-all-combobox";

        //PHUONGXA
        public const string DM_PhuongXa_GETLISTPAGING = "PhuongXa/get-list-paging";
        public const string DM_PhuongXa_GETBYID = "PhuongXa/get-by-id";
        public const string DM_PhuongXa_GETBYPOST = "PhuongXa/get-by-post";
        public const string DM_PhuongXa_INSERT = "PhuongXa/insert";
        public const string DM_PhuongXa_UPDATE = "PhuongXa/update";
        public const string DM_PhuongXa_DELETELIST = "PhuongXa/delete-list";
        public const string DM_PhuongXa_GETALLCOMBOBOX = "PhuongXa/get-all-combobox";

        //GIAIDOANDUAN
        public const string GIAIDOANDUAN_GETLIST = "giaidoanduan/get-list";
        public const string GIAIDOANDUAN_GETBYID = "giaidoanduan/get-by-id";
        public const string GIAIDOANDUAN_GETBYPOST = "giaidoanduan/get-by-post";
        public const string GIAIDOANDUAN_INSERT = "giaidoanduan/insert";
        public const string GIAIDOANDUAN_UPDATE = "giaidoanduan/update";
        public const string GIAIDOANDUAN_DELETELIST = "giaidoanduan/delete-list";
        public const string GIAIDOANDUAN_GETALLFORCOMBOBOX = "giaidoanduan/get-all-combobox";
        public const string GIAIDOANDUAN_GETALLMODELFORCOMBOBOX = "giaidoanduan/get-all-model-combobox";
        public const string GIAIDOANDUAN_GETALLFORCOMBOBOX_CONGVIEC = "giaidoanduan/get-all-combobox-congviec";
        public const string GIAIDOANDUAN_GETLISTGIAIDOAN = "giaidoanduan/get-all-giai-doan";

        public const string GIAIDOANDUAN_GETALLGIAIDOANNEW = "giaidoanduan/get-all-giai-doan-new";


        //LOAITAIKHOAN
        public const string LOAITAIKHOAN_GETLIST = "loaitaikhoan/get-list";
        public const string LOAITAIKHOAN_GETBYID = "loaitaikhoan/get-by-id";
        public const string LOAITAIKHOAN_GETBYPOST = "loaitaikhoan/get-by-post";
        public const string LOAITAIKHOAN_INSERT = "loaitaikhoan/insert";
        public const string LOAITAIKHOAN_UPDATE = "loaitaikhoan/update";
        public const string LOAITAIKHOAN_DELETELIST = "loaitaikhoan/delete-list";
        public const string LOAITAIKHOAN_GETALLFORCOMBOBOX = "loaitaikhoan/get-all-combobox";

        //CONGVIECTRONGGIAIDOAN
        public const string CONGVIECTRONGGIAIDOAN_GETLIST = "congviectronggiaidoan/get-list";
        public const string CONGVIECTRONGGIAIDOAN_GETBYID = "congviectronggiaidoan/get-by-id";
        public const string CONGVIECTRONGGIAIDOAN_GETBYPOST = "congviectronggiaidoan/get-by-post";
        public const string CONGVIECTRONGGIAIDOAN_GETBYPOSTFROMGIAIDOAN = "congviectronggiaidoan/get-by-post-from-giai-doan";
        public const string CONGVIECTRONGGIAIDOAN_INSERT = "congviectronggiaidoan/insert";
        public const string CONGVIECTRONGGIAIDOAN_UPDATE = "congviectronggiaidoan/update";
        public const string CONGVIECTRONGGIAIDOAN_DELETELIST = "congviectronggiaidoan/delete-list";
        public const string CONGVIECTRONGGIAIDOAN_GETALLCOMBOBOX = "congviectronggiaidoan/get-all-combobox";
        public const string CONGVIECTRONGGIAIDOAN_GETALLCOMBOBOXBYGIAIDOAN = "congviectronggiaidoan/get-all-combobox-by-giai-doan";
        public const string CONGVIECTRONGGIAIDOAN_GETCONGVIECGIAIDOAN = "congviectronggiaidoan/get-cong-viec-giai-doan";
        //TAMUNG
        public const string QUANLYTAMUNG_GETLIST = "quanlytamung/get-list";
        public const string QUANLYTAMUNG_GETBYID = "quanlytamung/get-by-id";
        public const string QUANLYTAMUNG_GETBYPOST = "quanlytamung/get-by-post";
        public const string QUANLYTAMUNG_INSERT = "quanlytamung/insert";
        public const string QUANLYTAMUNG_UPDATE = "quanlytamung/update";
        public const string QUANLYTAMUNG_DELETELIST = "quanlytamung/delete-list";
        public const string QUANLYTAMUNG_XETDUYET = "quanlytamung/xet-duyet";
        public const string QUANLYTAMUNG_GUICHONGUOITIEPTHEO = "quanlytamung/gui-cho-nguoi-tiep-theo";
        public const string QUANLYTAMUNG_CHECKISTRAVE = "quanlytamung/check-is-tra-ve";
        public const string QUANLYTAMUNG_GETALLCOMBOBOXFORQUANLYCHI = "quanlytamung/get-all-combobox-for-quan-ly-chi";
        public const string QUANLYTAMUNG_GETLIST_CHUAHOANUNG = "quanlytamung/get-list-chua-hoan-ung";

        //TAMUNG THANHTOAN
        public const string QUANLYTHANHTOANTAMUNG_GETLIST = "quanlythanhtoantamung/get-list";
        public const string QUANLYTHANHTOANTAMUNG_GETBYID = "quanlythanhtoantamung/get-by-id";
        public const string QUANLYTHANHTOANTAMUNG_GETBYPOST = "quanlythanhtoantamung/get-by-post";
        public const string QUANLYTHANHTOANTAMUNG_INSERT = "quanlythanhtoantamung/insert";
        public const string QUANLYTHANHTOANTAMUNG_UPDATE = "quanlythanhtoantamung/update";
        public const string QUANLYTHANHTOANTAMUNG_DELETELIST = "quanlythanhtoantamung/delete-list";
        public const string QUANLYTHANHTOANTAMUNG_CHECKISTRAVE = "quanlythanhtoantamung/check-is-tra-ve";
        public const string QUANLYTHANHTOANTAMUNG_GETLISTTAMUNGCHUADUOCSUDUNG = "quanlythanhtoantamung/get-list-tam-ung-chua-duoc-su-dung";
        public const string QUANLYTHANHTOANTAMUNG_XETDUYET = "quanlythanhtoantamung/xet-duyet";
        public const string QUANLYTHANHTOANTAMUNG_GUICHONGUOITIEPTHEO = "quanlythanhtoantamung/gui-cho-nguoi-tiep-theo";
        public const string QUANLYTHANHTOANTAMUNG_GETALLCOMBOBOXFORQUANLYCHI = "quanlythanhtoantamung/get-all-combobox-for-quan-ly-chi";

        // THANH TOÁN TẠM ỨNG - CHI TIẾT
        public const string QUANLYTHANHTOANTAMUNG_CHITIET_GETLIST = "QuanLyThanhToanTamUngChiTiet/get-list-paging";
        public const string QUANLYTHANHTOANTAMUNG_CHITIET_INSERT = "QuanLyThanhToanTamUngChiTiet/insert";
        public const string QUANLYTHANHTOANTAMUNG_CHITIET_UPDATE = "QuanLyThanhToanTamUngChiTiet/update";
        public const string QUANLYTHANHTOANTAMUNG_CHITIET_DELETELIST = "QuanLyThanhToanTamUngChiTiet/delete-list";
        public const string QUANLYTHANHTOANTAMUNG_CHITIET_SAOCHEP = "QuanLyThanhToanTamUngChiTiet/sao-chep-tu-chi-tiet-tam-ung";

        //TAMUNG DE NGHI THANHTOAN
        public const string QUANLYDENGHITHANHTOAN_GETLIST = "quanlydenghithanhtoan/get-list";
        public const string QUANLYDENGHITHANHTOAN_GETBYID = "quanlydenghithanhtoan/get-by-id";
        public const string QUANLYDENGHITHANHTOAN_GETBYPOST = "quanlydenghithanhtoan/get-by-post";
        public const string QUANLYDENGHITHANHTOAN_INSERT = "quanlydenghithanhtoan/insert";
        public const string QUANLYDENGHITHANHTOAN_UPDATE = "quanlydenghithanhtoan/update";
        public const string QUANLYDENGHITHANHTOAN_DELETELIST = "quanlydenghithanhtoan/delete-list";
        public const string QUANLYDENGHITHANHTOAN_XETDUYET = "quanlydenghithanhtoan/xet-duyet";
        public const string QUANLYDENGHITHANHTOAN_GUICHONGUOITIEPTHEO = "quanlydenghithanhtoan/gui-cho-nguoi-tiep-theo";
        public const string QUANLYDENGHITHANHTOAN_CHECKISTRAVE = "quanlydenghithanhtoan/check-is-tra-ve";
        public const string QUANLYDENGHITHANHTOAN_GETALLCOMBOBOXFORQUANLYCHI = "quanlydenghithanhtoan/get-all-combobox-for-quan-ly-chi";

        // ĐỀ NGHỊ THANH TOÁN TẠM ỨNG - CHI TIẾT
        public const string QUANLYDENGHITHANHTOAN_CHITIET_GETLIST = "QuanLyDeNghiThanhToan_ChiTiet/get-list-paging";
        public const string QUANLYDENGHITHANHTOAN_CHITIET_INSERT = "QuanLyDeNghiThanhToan_ChiTiet/insert";
        public const string QUANLYDENGHITHANHTOAN_CHITIET_UPDATE = "QuanLyDeNghiThanhToan_ChiTiet/update";
        public const string QUANLYDENGHITHANHTOAN_CHITIET_DELETELIST = "QuanLyDeNghiThanhToan_ChiTiet/delete-list";

        //CHUCVU
        public const string CHUCVU_GETALLFORCOMBOBOX = "chucvu/get-all-combobox";
        public const string CHUCVU_GETLIST = "chucvu/get-list";
        public const string CHUCVU_GETBYID = "chucvu/get-by-id";
        public const string CHUCVU_GETBYPOST = "chucvu/get-by-post";
        public const string CHUCVU_INSERT = "chucvu/insert";
        public const string CHUCVU_UPDATE = "chucvu/update";
        public const string CHUCVU_DELETE = "chucvu/delete";
        public const string CHUCVU_DELETELIST = "chucvu/delete-list";
        public const string CHUCVU_GETALLVTVL = "chucvu/get-all-vtvl";
        public const string CHUCVU_LUONG = "chucvu/get-luong";

        //CHUCDANH
        public const string CHUCDANH_GETALLFORCOMBOBOX = "chucdanh/get-all-combobox";
        public const string CHUCDANH_GETALLFORCOMBOBOX_GROUPNHOMCHUCDANH = "chucdanh/get-all-combobox-group-nhomchucdanh";
        public const string CHUCDANH_GETLIST = "chucdanh/get-list";
        public const string CHUCDANH_GETBYID = "chucdanh/get-by-id";
        public const string CHUCDANH_GETBYPOST = "chucdanh/get-by-post";
        public const string CHUCDANH_INSERT = "chucdanh/insert";
        public const string CHUCDANH_UPDATE = "chucdanh/update";
        public const string CHUCDANH_DELETELIST = "chucdanh/delete-list";

        //NHOMCHUCDANH
        public const string NHOMCHUCDANH_GETALLFORCOMBOBOX = "nhomchucdanh/get-all-combobox";
        public const string NHOMCHUCDANH_GETLIST = "nhomchucdanh/get-list";
        public const string NHOMCHUCDANH_GETBYID = "nhomchucdanh/get-by-id";
        public const string NHOMCHUCDANH_GETBYPOST = "nhomchucdanh/get-by-post";
        public const string NHOMCHUCDANH_INSERT = "nhomchucdanh/insert";
        public const string NHOMCHUCDANH_UPDATE = "nhomchucdanh/update";
        public const string NHOMCHUCDANH_DELETELIST = "nhomchucdanh/delete-list";

        //HINHTHUCDAOTAO
        public const string HINHTHUCDAOTAO_GETALLFORCOMBOBOX = "hinhthucdaotao/get-all-combobox";
        public const string HINHTHUCDAOTAO_GETLIST = "hinhthucdaotao/get-list";
        public const string HINHTHUCDAOTAO_GETBYID = "hinhthucdaotao/get-by-id";
        public const string HINHTHUCDAOTAO_GETBYPOST = "hinhthucdaotao/get-by-post";
        public const string HINHTHUCDAOTAO_INSERT = "hinhthucdaotao/insert";
        public const string HINHTHUCDAOTAO_UPDATE = "hinhthucdaotao/update";
        public const string HINHTHUCDAOTAO_DELETELIST = "hinhthucdaotao/delete-list";


        //LOAIHOPDONGLAODONG
        public const string LOAIHOPDONGLAODONG_GETALLFORCOMBOBOX = "loaihopdonglaodong/get-all-combobox";
        public const string LOAIHOPDONGLAODONG_GETLIST = "loaihopdonglaodong/get-list";
        public const string LOAIHOPDONGLAODONG_GETBYID = "loaihopdonglaodong/get-by-id";
        public const string LOAIHOPDONGLAODONG_GETBYPOST = "loaihopdonglaodong/get-by-post";
        public const string LOAIHOPDONGLAODONG_INSERT = "loaihopdonglaodong/insert";
        public const string LOAIHOPDONGLAODONG_UPDATE = "loaihopdonglaodong/update";
        public const string LOAIHOPDONGLAODONG_DELETELIST = "loaihopdonglaodong/delete-list";

        //VITRIVIECLAM
        public const string VITRIVIECLAM_GETTREE = "vitrivieclam/get-tree";
        public const string VITRIVIECLAM_GETNHANSU = "vitrivieclam/get-nhan-su";
        public const string VITRIVIECLAM_GETHOPDONG = "vitrivieclam/get-hop-dong";
        public const string VITRIVIECLAM_GETDUAN = "vitrivieclam/get-du-an";
        public const string VITRIVIECLAM_PHANCONG = "vitrivieclam/phan-cong";


        public const string DM_HINHTHUCKHENTHUONG_GETALLFORCOMBOBOX = "hinhthuckhenthuong/get-all-combobox";
        public const string DM_HINHTHUCKHENTHUONG_GETLIST = "hinhthuckhenthuong/get-list";
        public const string DM_HINHTHUCKHENTHUONG_GETBYID = "hinhthuckhenthuong/get-by-id";
        public const string DM_HINHTHUCKHENTHUONG_GETBYPOST = "hinhthuckhenthuong/get-by-post";
        public const string DM_HINHTHUCKHENTHUONG_INSERT = "hinhthuckhenthuong/insert";
        public const string DM_HINHTHUCKHENTHUONG_UPDATE = "hinhthuckhenthuong/update";
        public const string DM_HINHTHUCKHENTHUONG_DELETELIST = "hinhthuckhenthuong/delete-list";

        //DM_DANHHIEUKHENTHUONG
        public const string DM_DANHHIEUKHENTHUONG_GETALLFORCOMBOBOX = "danhhieukhenthuong/get-all-combobox";
        public const string DM_DANHHIEUKHENTHUONG_GETLIST = "danhhieukhenthuong/get-list";
        public const string DM_DANHHIEUKHENTHUONG_GETBYID = "danhhieukhenthuong/get-by-id";
        public const string DM_DANHHIEUKHENTHUONG_GETBYPOST = "danhhieukhenthuong/get-by-post";
        public const string DM_DANHHIEUKHENTHUONG_INSERT = "danhhieukhenthuong/insert";
        public const string DM_DANHHIEUKHENTHUONG_UPDATE = "danhhieukhenthuong/update";
        public const string DM_DANHHIEUKHENTHUONG_DELETELIST = "danhhieukhenthuong/delete-list";

        //KHENTHUONGKYLUAT
        public const string KHENTHUONGKYLUAT_GETLIST = "khenthuongkyluat/get-list";
        public const string KHENTHUONGKYLUAT_GETBYID = "khenthuongkyluat/get-by-id";
        public const string KHENTHUONGKYLUAT_GETBYPOST = "khenthuongkyluat/get-by-post";
        public const string KHENTHUONGKYLUAT_INSERT = "khenthuongkyluat/insert";
        public const string KHENTHUONGKYLUAT_UPDATE = "khenthuongkyluat/update";
        public const string KHENTHUONGKYLUAT_DELETELIST = "khenthuongkyluat/delete-list";
        public const string KHENTHUONGKYLUAT_GETBYNHANSUID = "khenthuongkyluat/get-by-nhansu-id";
        public const string KHENTHUONGKYLUAT_GETLISTNHANSU = "khenthuongkyluat/get-list-nhansu";

        //MOIQUANHE
        public const string DM_MOIQUANHE_GETALLCOMBOBOX = "moiquanhe/get-all-combobox";

        //HESOLUONG (BACLUONG THEO CHUCDANH)
        public const string HESOLUONG_GETALLFORCOMBOBOX = "hesoluong/get-all-combobox";
        public const string HESOLUONG_GETLIST = "hesoluong/get-list";
        public const string HESOLUONG_GETBYID = "hesoluong/get-by-id";
        public const string HESOLUONG_GETBYPOST = "hesoluong/get-by-post";
        public const string HESOLUONG_INSERT = "hesoluong/insert";
        public const string HESOLUONG_UPDATE = "hesoluong/update";
        public const string HESOLUONG_DELETELIST = "hesoluong/delete-list";


        //CONGTAC_PHUONGTIEN
        public const string CONGTAC_PHUONGTIEN_GETALLFORCOMBOBOX = "congtac_phuongtien/get-all-combobox";//xemlai
        public const string CONGTAC_PHUONGTIEN_GETLIST = "CONGTAC_PHUONGTIEN/get-list";
        public const string CONGTAC_PHUONGTIEN_GETBYID = "CONGTAC_PHUONGTIEN/get-by-id";
        public const string CONGTAC_PHUONGTIEN_GETBYPOST = "CONGTAC_PHUONGTIEN/get-by-post";
        public const string CONGTAC_PHUONGTIEN_INSERT = "CONGTAC_PHUONGTIEN/insert";
        public const string CONGTAC_PHUONGTIEN_UPDATE = "CONGTAC_PHUONGTIEN/update";
        public const string CONGTAC_PHUONGTIEN_DELETE = "CONGTAC_PHUONGTIEN/delete";
        public const string CONGTAC_PHUONGTIEN_DELETELIST = "CONGTAC_PHUONGTIEN/delete-list";

        //QUANLYXE
        public const string QUANLYXE_GETALLFORCOMBOBOX = "QUANLYXE/get-all-combobox";//xemlai
        public const string QUANLYXE_GETLIST = "QUANLYXE/get-list";
        public const string QUANLYXE_GETBYID = "QUANLYXE/get-by-id";
        public const string QUANLYXE_GETBYPOST = "QUANLYXE/get-by-post";
        public const string QUANLYXE_INSERT = "QUANLYXE/insert";
        public const string QUANLYXE_UPDATE = "QUANLYXE/update";
        public const string QUANLYXE_DELETE = "QUANLYXE/delete";
        public const string QUANLYXE_DELETELIST = "QUANLYXE/delete-list";

        //BAOCAOCONGTAC
        public const string BAOCAOCONGTAC_GETALLFORCOMBOBOX = "BAOCAOCONGTAC/get-all-combobox";//xemlai
        public const string BAOCAOCONGTAC_GETLIST = "BAOCAOCONGTAC/get-list";
        //public const string BAOCAOCONGTAC_GETLISTPAGING = "BAOCAOCONGTAC/get-list";
        public const string BAOCAOCONGTAC_GETBYID = "BAOCAOCONGTAC/get-by-id";
        public const string BAOCAOCONGTAC_GETBYPOST = "BAOCAOCONGTAC/get-by-post";
        public const string BAOCAOCONGTAC_INSERT = "BAOCAOCONGTAC/insert";
        public const string BAOCAOCONGTAC_UPDATE = "BAOCAOCONGTAC/update";
        public const string BAOCAOCONGTAC_DELETE = "BAOCAOCONGTACdelete";
        public const string BAOCAOCONGTAC_DELETELIST = "BAOCAOCONGTAC/delete-list";

        //LYDO
        public const string LYDO_GETALLFORCOMBOBOX = "lydo/get-all-combobox";
        public const string LYDO_GETALLFORCOMBOBOX_CHI = "lydo/get-all-combobox-chi";
        public const string LYDO_GETLIST = "lydo/get-list";
        public const string LYDO_GETBYID = "lydo/get-by-id";
        public const string LYDO_GETBYPOST = "lydo/get-by-post";
        public const string LYDO_INSERT = "lydo/insert";
        public const string LYDO_UPDATE = "lydo/update";
        public const string LYDO_DELETE = "lydo/delete";
        public const string LYDO_DELETELIST = "lydo/delete-list";

        //LOAITAICHINH
        public const string LOAITAICHINH_GETALLFORCOMBOBOX = "loaitaichinh/get-all-combobox";
        public const string LOAITAICHINH_GETLIST = "loaitaichinh/get-list";
        public const string LOAITAICHINH_GETBYID = "loaitaichinh/get-by-id";
        public const string LOAITAICHINH_GETBYPOST = "loaitaichinh/get-by-post";
        public const string LOAITAICHINH_INSERT = "loaitaichinh/insert";
        public const string LOAITAICHINH_UPDATE = "loaitaichinh/update";
        public const string LOAITAICHINH_DELETE = "loaitaichinh/delete";
        public const string LOAITAICHINH_DELETELIST = "loaitaichinh/delete-list";

        //LOAIHOPDONG
        public const string LOAIHOPDONG_GETALLFORCOMBOBOX = "loaihopdong/get-all-combobox";
        public const string LOAIHOPDONG_GETLIST = "loaihopdong/get-list";
        public const string LOAIHOPDONG_GETBYID = "loaihopdong/get-by-id";
        public const string LOAIHOPDONG_GETBYPOST = "loaihopdong/get-by-post";
        public const string LOAIHOPDONG_INSERT = "loaihopdong/insert";
        public const string LOAIHOPDONG_UPDATE = "loaihopdong/update";
        public const string LOAIHOPDONG_DELETE = "loaihopdong/delete";
        public const string LOAIHOPDONG_DELETELIST = "loaihopdong/delete-list";

        //LOAIHOPDONG
        public const string LOAICONGVIEC_GETALLFORCOMBOBOX = "loaicongviec/get-all-combobox";
        public const string LOAICONGVIEC_GETLIST = "loaicongviec/get-list";
        public const string LOAICONGVIEC_GETBYID = "loaicongviec/get-by-id";
        public const string LOAICONGVIEC_GETBYPOST = "loaicongviec/get-by-post";
        public const string LOAICONGVIEC_INSERT = "loaicongviec/insert";
        public const string LOAICONGVIEC_UPDATE = "loaicongviec/update";
        public const string LOAICONGVIEC_DELETE = "loaicongviec/delete";
        public const string LOAICONGVIEC_DELETELIST = "loaicongviec/delete-list";

        //LOAITAIKHOAN
        public const string LOAIHOSO_GETALLFORCOMBOBOX = "loaihoso/get-all-combobox";
        public const string LOAIHOSO_GETLIST = "loaihoso/get-list";
        public const string LOAIHOSO_GETBYID = "loaihoso/get-by-id";
        public const string LOAIHOSO_GETBYPOST = "loaihoso/get-by-post";
        public const string LOAIHOSO_INSERT = "loaihoso/insert";
        public const string LOAIHOSO_UPDATE = "loaihoso/update";
        public const string LOAIHOSO_DELETE = "loaihoso/delete";
        public const string LOAIHOSO_DELETELIST = "loaihoso/delete-list";

        //QUANLYCHUNGTU
        public const string QUANLYCHUNGTU_GETLIST = "quanlychungtu/get-list";
        public const string QUANLYCHUNGTU_GETBYID = "quanlychungtu/get-by-id";
        public const string QUANLYCHUNGTU_GETBYPOST = "quanlychungtu/get-by-post";
        public const string QUANLYCHUNGTU_INSERT = "quanlychungtu/insert";
        public const string QUANLYCHUNGTU_UPDATE = "quanlychungtu/update";
        public const string QUANLYCHUNGTU_DELETE = "quanlychungtu/delete";
        public const string QUANLYCHUNGTU_DELETELIST = "quanlychungtu/delete-list";
        public const string QUANLYCHUNGTU_GETALLCOMBOBOXLOAICHUNGTU = "quanlychungtu/getallcombobox_loaichungtu";
        public const string QUANLYCHUNGTU_GETALLCOMBOBOXCHUNGTU = "quanlychungtu/getallcombobox_chungtu";

        //QUANLYVANBAN
        public const string QUANLYVANBAN_GETLIST = "quanlyvanban/get-list";
        public const string QUANLYVANBAN_GETBYID = "quanlyvanban/get-by-id";
        public const string QUANLYVANBAN_GETBYPOST = "quanlyvanban/get-by-post";
        public const string QUANLYVANBAN_INSERT = "quanlyvanban/insert";
        public const string QUANLYVANBAN_UPDATE = "quanlyvanban/update";
        public const string QUANLYVANBAN_DELETE = "quanlyvanban/delete";
        public const string QUANLYVANBAN_DELETELIST = "quanlyvanban/delete-list";
        public const string QUANLYVANBAN_GETALLCOMBOBOX = "quanlyvanban/getallcombobox";
        public const string QUANLYVANBAN_CHUYEN = "quanlyvanban/chuyen";
        public const string QUANLYVANBAN_LUANCHUYEN = "quanlyvanban/luan-chuyen";
        public const string QUANLYVANBAN_CAPNHATLUANCHUYEN = "quanlyvanban/cap-nhat-luan-chuyen";

        //QUOCTICH
        public const string QUOCTICH_GETALLFORCOMBOBOX = "quoctich/get-all-combobox";

        //TONGIAO
        public const string TONGIAO_GETALLFORCOMBOBOX = "tongiao/get-all-combobox";

        //DANTOC
        public const string DANTOC_GETALLFORCOMBOBOX = "dantoc/get-all-combobox";

        // LOẠI PHÉP
        public const string LOAIPHEP_GETLIST = "loaiphep/get-list";
        public const string LOAIPHEP_GETBYID = "loaiphep/get-by-id";
        public const string LOAIPHEP_GETBYPOST = "loaiphep/get-by-post";
        public const string LOAIPHEP_INSERT = "loaiphep/insert";
        public const string LOAIPHEP_UPDATE = "loaiphep/update";
        public const string LOAIPHEP_DELETELIST = "loaiphep/delete-list";
        public const string LOAIPHEP_GETALLCOMBOBOX = "loaiphep/get-all-combobox";

        //DONVITINH
        public const string DONVITINH_GETALLFORCOMBOBOX = "donvitinh/get-all-combobox";

        //CHUNGLOAITAISAN
        public const string CHUNGLOAITAISAN_GETALLFORCOMBOBOX = "chungloaitaisan/get-all-combobox";
        public const string CHUNGLOAITAISAN_DANHSACH = "chungloaitaisan/danh-sach";
        public const string CHUNGLOAITAISAN_THEM = "chungloaitaisan/them";
        public const string CHUNGLOAITAISAN_SUA = "chungloaitaisan/sua";
        public const string CHUNGLOAITAISAN_XOA = "chungloaitaisan/xoa";

        //LOAITAISAN
        public const string LOAITAISAN_GETALLFORCOMBOBOX = "loaitaisan/get-all-combobox";
        public const string LOAITAISAN_GETLIST = "loaitaisan/get-list";
        public const string LOAITAISAN_GETBYID = "loaitaisan/get-by-id";
        public const string LOAITAISAN_GETBYPOST = "loaitaisan/get-by-post";
        public const string LOAITAISAN_INSERT = "loaitaisan/insert";
        public const string LOAITAISAN_UPDATE = "loaitaisan/update";
        public const string LOAITAISAN_DELETE = "loaitaisan/delete";
        public const string LOAITAISAN_DELETELIST = "loaitaisan/delete-list";

        // LOẠI HÀNG HÓA
        public const string LOAIHANGHOA_GETALLFORCOMBOBOX = "LoaiHangHoa/get-all-combobox";
        public const string LOAIHANGHOA_GETLIST = "LoaiHangHoa/get-list";
        public const string LOAIHANGHOA_GETBYID = "LoaiHangHoa/get-by-id";
        public const string LOAIHANGHOA_GETBYPOST = "LoaiHangHoa/get-by-post";
        public const string LOAIHANGHOA_INSERT = "LoaiHangHoa/insert";
        public const string LOAIHANGHOA_UPDATE = "LoaiHangHoa/update";
        public const string LOAIHANGHOA_DELETELIST = "LoaiHangHoa/delete-list";

        // NHÀ CUNG CẤP
        public const string HANGSANXUAT_GETALLFORCOMBOBOX = "NhaCungCap/get-all-combobox";
        public const string HANGSANXUAT_GETLIST = "HangSanXuat/get-list";
        public const string HANGSANXUAT_GETBYID = "HangSanXuat/get-by-id";
        public const string HANGSANXUAT_GETBYPOST = "HangSanXuat/get-by-post";
        public const string HANGSANXUAT_INSERT = "HangSanXuat/insert";
        public const string HANGSANXUAT_UPDATE = "HangSanXuat/update";
        public const string HANGSANXUAT_DELETE = "HangSanXuat/delete";
        public const string HANGSANXUAT_DELETELIST = "HangSanXuat/delete-list";
        // HÃNG SẢN XUẤT
        public const string NHACUNGCAP_GETALLFORCOMBOBOX = "NhaCungCap/get-all-combobox";
        public const string NHACUNGCAP_GETLIST = "NhaCungCap/get-list";
        public const string NHACUNGCAP_GETBYID = "NhaCungCap/get-by-id";
        public const string NHACUNGCAP_GETBYPOST = "NhaCungCap/get-by-post";
        public const string NHACUNGCAP_INSERT = "NhaCungCap/insert";
        public const string NHACUNGCAP_UPDATE = "NhaCungCap/update";
        public const string NHACUNGCAP_DELETE = "NhaCungCap/delete";
        public const string NHACUNGCAP_DELETELIST = "NhaCungCap/delete-list";

        //PHANLOAITHUCHI
        public const string PHANLOAITHUCHI_GETALLFORCOMBOBOX = "phanloaithuchi/get-all-combobox";
        public const string PHANLOAITHUCHI_GETLIST = "phanloaithuchi/get-list";
        public const string PHANLOAITHUCHI_GETBYID = "phanloaithuchi/get-by-id";
        public const string PHANLOAITHUCHI_GETBYPOST = "phanloaithuchi/get-by-post";
        public const string PHANLOAITHUCHI_INSERT = "phanloaithuchi/insert";
        public const string PHANLOAITHUCHI_UPDATE = "phanloaithuchi/update";
        public const string PHANLOAITHUCHI_DELETE = "phanloaithuchi/delete";
        public const string PHANLOAITHUCHI_DELETELIST = "phanloaithuchi/delete-list";

        //TAIKHOANCHUYEN
        public const string TAIKHOANCHUYEN_GETALLFORCOMBOBOX = "taikhoanchuyen/get-all-combobox";
        public const string TAIKHOANCHUYEN_GETLIST = "taikhoanchuyen/get-list";
        public const string TAIKHOANCHUYEN_GETBYID = "taikhoanchuyen/get-by-id";
        public const string TAIKHOANCHUYEN_GETBYPOST = "taikhoanchuyen/get-by-post";
        public const string TAIKHOANCHUYEN_INSERT = "taikhoanchuyen/insert";
        public const string TAIKHOANCHUYEN_UPDATE = "taikhoanchuyen/update";
        public const string TAIKHOANCHUYEN_DELETE = "taikhoanchuyen/delete";
        public const string TAIKHOANCHUYEN_DELETELIST = "taikhoanchuyen/delete-list";

        //KEHOACHMAU
        public const string KEHOACHMAU_GETALLFORCOMBOBOX = "kehoachmau/get-all-combobox";
        public const string KEHOACHMAU_GETLIST = "kehoachmau/get-list";
        public const string KEHOACHMAU_GETBYID = "kehoachmau/get-by-id";
        public const string KEHOACHMAU_GETBYPOST = "kehoachmau/get-by-post";
        public const string KEHOACHMAU_INSERT = "kehoachmau/insert";
        public const string KEHOACHMAU_UPDATE = "kehoachmau/update";
        public const string KEHOACHMAU_DELETE = "kehoachmau/delete";
        public const string KEHOACHMAU_DELETELIST = "kehoachmau/delete-list";
        public const string KEHOACHMAU_INSERTCOPY = "kehoachmau/insert-copy";

        //KEHOACHMAU_CHITIET
        public const string KEHOACHMAU_CHITIET_GETALLFORCOMBOBOX = "kehoachmau_chitiet/get-all-combobox";
        public const string KEHOACHMAU_CHITIET_GETLIST = "kehoachmau_chitiet/get-list";
        public const string KEHOACHMAU_CHITIET_GETBYID = "kehoachmau_chitiet/get-by-id";
        public const string KEHOACHMAU_CHITIET_GETBYPOST = "kehoachmau_chitiet/get-by-post";
        public const string KEHOACHMAU_CHITIET_INSERT = "kehoachmau_chitiet/insert";
        public const string KEHOACHMAU_CHITIET_UPDATE = "kehoachmau_chitiet/update";
        public const string KEHOACHMAU_CHITIET_DELETE = "kehoachmau_chitiet/delete";
        public const string KEHOACHMAU_CHITIET_DELETELIST = "kehoachmau_chitiet/delete-list";

        // CHỦ ĐẦU TƯ
        public const string DM_CHUDAUTU_GETLIST = "chudautu/get-list";
        public const string DM_CHUDAUTU_GETBYID = "chudautu/get-by-id";
        public const string DM_CHUDAUTU_GETBYPOST = "chudautu/get-by-post";
        public const string DM_CHUDAUTU_INSERT = "chudautu/insert";
        public const string DM_CHUDAUTU_UPDATE = "chudautu/update";
        public const string DM_CHUDAUTU_DELETELIST = "chudautu/delete-list";
        public const string DM_CHUDAUTU_GOP = "chudautu/gop";   // Phase 21: gộp khách trùng
        public const string DM_CHUDAUTU_LOGO_LIST = "chudautu/logo-list";   // Phase 21b: logo / tên đơn vị
        public const string DM_CHUDAUTU_LOGO_LUU = "chudautu/logo-luu";
        public const string DM_CHUDAUTU_LOGO_THEO_DUAN = "chudautu/logo-theo-duan";
        public const string DM_CHUDAUTU_GETALLCOMBOBOX = "chudautu/get-all-combobox";

        // LOẠI CHI PHÍ
        public const string DM_LOAICHIPHI_GETLIST = "loaichiphi/get-list";
        public const string DM_LOAICHIPHI_GETBYID = "loaichiphi/get-by-id";
        public const string DM_LOAICHIPHI_GETBYPOST = "loaichiphi/get-by-post";
        public const string DM_LOAICHIPHI_INSERT = "loaichiphi/insert";
        public const string DM_LOAICHIPHI_UPDATE = "loaichiphi/update";
        public const string DM_LOAICHIPHI_DELETELIST = "loaichiphi/delete-list";
        public const string DM_LOAICHIPHI_GETALLCOMBOBOX = "loaichiphi/get-all-combobox";

        // LOẠI DỰ ÁN
        public const string DM_LOAIDUAN_GETALLCOMBOBOX = "loaiduan/get-all-combobox";

        // PHÂN CÔNG DỰ ÁN
        public const string DA_PHANCONGDUAN_GETLIST = "phancongduan/get-list";
        public const string DA_PHANCONGDUAN_GETBYPOST = "phancongduan/get-by-post";
        public const string DA_PHANCONGDUAN_UPDATE = "phancongduan/update";

        //Công việc
        public const string CONGVIEC_GETALLFORCOMBOBOX = "congviec/get-all-combobox";
        public const string CONGVIEC_GETLIST = "congviec/get-list";
        public const string CONGVIEC_GETBYID = "congviec/get-by-id";
        public const string CONGVIEC_GETBYPOST = "congviec/get-by-post";
        public const string CONGVIEC_INSERT = "congviec/insert";
        public const string CONGVIEC_UPDATE = "congviec/update";
        public const string CONGVIEC_DELETELIST = "congviec/delete-list";

        //NƠI LÀM VIỆC CHỈNH LÝ
        public const string NOILAMVIECCHINHLY_GETALLFORCOMBOBOX = "NoiLamViecChinhLy/get-all-combobox";

        public const string TRANGTHAITAISAN_GETALLFORCOMBOBOX = "trangthaitaisan/get-all-combobox";

        // TÀI KHOẢN KẾ TOÁN
        public const string DM_TAIKHOANKETOAN_GETALLCOMBOBOX = "taikhoanketoan/get-all-combobox";

        #endregion

        #region NGANHANG
        public const string NGANHANG_GETLIST = "nganhang/get-list";
        public const string NGANHANG_GETBYID = "nganhang/get-by-id";
        public const string NGANHANG_GETBYPOST = "nganhang/get-by-post";
        public const string NGANHANG_INSERT = "nganhang/insert";
        public const string NGANHANG_UPDATE = "nganhang/update";
        public const string NGANHANG_DELETELIST = "nganhang/delete-list";
        public const string NGANHANG_GETALLFORCOMBOBOX = "nganhang/get-all-combobox";
        #endregion

        #region ThongKeKetQua
        public const string THONGKEKETQUACONGVIEC_GETKETQUA = "THONGKEKETQUACONGVIEC/get-ket-qua";
        public const string THONGKEKETQUACONGVIEC_GETKETQUATUAN = "THONGKEKETQUACONGVIEC/get-ket-qua-tuan";
        public const string THONGKEKETQUACONGVIEC_GETKETQUAP = "THONGKEKETQUACONGVIEC/get-ket-qua-phong";
        public const string THONGKEKETQUACONGVIEC_GETKETQUATUANP = "THONGKEKETQUACONGVIEC/get-ket-qua-tuan-phong";
        public const string THONGKEKETQUACONGVIEC_GETKETQUADUAN = "THONGKEKETQUACONGVIECDUAN/get-ket-qua-duan";

        // BÁO CÁO NHÂN SỰ CÔNG VIỆC
        public const string BAOCAO_NHANSU_CONGVIEC_EXPORT = "BAOCAONHANSUCONGVIEC/export";
        #endregion

        #region Quản lý nhân sự chỉnh lý
        //NHÂN SỰ
        public const string NHANSUDUAN_GETLIST = "NhanSuDuAn/nhan-su-chinh-ly-get-list";
        public const string NHANSUDUAN_CONGVIEC_GETLIST = "NhanSuDuAn/nhan-su-chinh-ly-cong-viec-get-list";
        public const string NHANSUDUAN_CONGVIEC_GETBYNHANSUID = "NhanSuDuAn/get-cong-viec-by-nhan-su";
        public const string NHANSUDUAN_NOILAMVIEC_GETBYNHANSUID = "NhanSuDuAn/get-noi-lam-viec-by-nhan-su";
        public const string NHANSUDUAN_INSERTORUPDATE = "NhanSuDuAn/insert-or-update";
        //CHẤM CÔNG
        public const string CHAMCONGNHANSUDUAN_GETLIST = "ChamCongNhanSuDuAn/get-list";
        public const string CHAMCONGNHANSUDUAN_NEW_GETLIST = "ChamCongNhanSuDuAn/get-list-new";
        public const string CHAMCONGNHANSUDUAN_GETBYPOST = "ChamCongNhanSuDuAn/get-by-post";
        public const string CHAMCONGNHANSUDUAN_INSERTORUPDATE = "ChamCongNhanSuDuAn/insert-or-update";
        public const string CHAMCONGNHANSUDUAN_DELETELIST = "ChamCongNhanSuDuAn/delete-list";
        public const string CHAMCONGNHANSUDUAN_CHAMCONG_DELETELIST = "ChamCongNhanSuDuAn/delete-list-cham-cong";
        public const string CHAMCONGNHANSUDUAN_BANGCHAMCONG_EXPORT = "ChamCongNhanSuDuAn/bang-cham-cong-export";
        public const string CHAMCONGNHANSUDUAN_DUANBYALLNHANSUCHINHLY_GETFORCOMBOBOX = "ChamCongNhanSuDuAn/get-du-an-by-nhan-su-chinh-ly-combobox";
        public const string CHAMCONGNHANSUDUAN_NOILAMVIECBYDUAN_GETFORCOMBOBOX = "ChamCongNhanSuDuAn/get-noi-lam-viec-by-du-an-combobox";
        //BẢNG LƯƠNG
        public const string BANGLUONGCHINHLY_GETLIST = "BangLuongChinhLy/get-list";
        public const string BANGLUONGCHINHLY_EXPORT = "BangLuongChinhLy/export";
        public const string BANGLUONGCHINHLY_GIAODICH_EXPORT = "BangLuongChinhLy/giao-dich-export";
        public const string BANGLUONGCHINHLY_TONGHOP_EXPORT = "BangLuongChinhLy/export-tong-hop";
        public const string BANGLUONGTONGHOP_EXPORT = "BangLuongTongHop/export";
        //BẢNG CÔNG
        public const string BANGCONGCHINHLY_GETLIST = "BangCong/get-list";
        public const string BANGCONGCHINHLY_NHANSUBYNOILAMVIEC_GETFORCOMBOBOX = "BangCong/get-nhan-su-by-noi-lam-viec-combobox";
        #endregion

        #region BẢNG CHẤM CÔNG THEO GIỜ 
        public const string BANGCHAMCONGTHEOGIO_DULIEU = "BangChamCongTheoGio/du-lieu";
        public const string BANGCHAMCONGTHEOGIOCOTONGGIO_EXPORT = "BangChamCongTheoGio/export";
        ///
        #region DUAN
        //QUANLYCONGVIEC
        public const string QUANLYCONGVIEC_GETLIST = "quanlycongviec/get-list";
        public const string QUANLYCONGVIEC_GETLISTCHITIETCONGVIECCON = "quanlycongviec/get-list-chi-tiet-congvieccon";
        public const string QUANLYCONGVIEC_GETLIST_PHANVIEC = "quanlycongviec/get-list-phan-viec";
        public const string QUANLYCONGVIEC_DEMTAB_PHANVIEC = "quanlycongviec/dem-tab-phan-viec";
        public const string QUANLYCONGVIEC_GIOCONG_GETLIST = "quanlycongviec/gio-cong/get-list";
        public const string QUANLYCONGVIEC_GIOCONG_DUYET = "quanlycongviec/gio-cong/duyet";
        public const string QUANLYCONGVIEC_GETLIST_PHANVIEC_FROMCHUDAUTU = "quanlycongviec/get-list-phan-viec-from-chu-dau-tu";
        public const string QUANLYCONGVIEC_GETLIST_PHANVIEC_CHUDAUTU = "quanlycongviec/get-list-phan-viec-chu-dau-tu";
        public const string QUANLYCONGVIEC_GETLIST_CONGVIECCON_GETBYID = "quanlycongviec/get-list-congvieccon-get-by-id";
        public const string QUANLYCONGVIEC_GETLIST_DUYETCONGVIECCON = "quanlycongviec/get-list-duyet-cong-viec";
        public const string QUANLYCONGVIEC_GETLIST_EDITCONGVIECCON = "quanlycongviec/get-list-edit-cong-viec";



        public const string QUANLYCONGVIEC_TONG = "quanlycongviec/get-tong";

        public const string QUANLYCONGVIEC_GETBYID = "quanlycongviec/get-by-id";
        public const string QUANLYCONGVIEC_GETBYPOST = "quanlycongviec/get-by-post";
        public const string QUANLYCONGVIEC_GETINFOCONGVIEC = "quanlycongviec/get-info-cong-viec";
        public const string QUANLYCONGVIEC_THONGKEXULYCONGVIEC = "quanlycongviec/thong-ke-xu-ly-cong-viec";




        public const string QUANLYCONGVIEC_INSERT = "quanlycongviec/insert";
        public const string QUANLYCONGVIEC_LUUVITRITRUYCAP = "quanlycongviec/luu-vi-tri-truy-cap";
        public const string QUANLYCONGVIEC_INSERTKEHOACHBATCH = "quanlycongviec/import-ke-hoach-batch";

        public const string QUANLYCONGVIEC_UPDATE = "quanlycongviec/update";
        public const string QUANLYCONGVIEC_POSTCONGVIECCONNEW = "quanlycongviec/post-cong-viec-con-new";


        public const string QUANLYCONGVIEC_PHEDUYETCONGVIECCON = "quanlycongviec/phe-duyet-cong-viec-con";
        public const string QUANLYCONGVIEC_UPDATECONGVIECCON = "quanlycongviec/update-cong-viec-con";
        public const string QUANLYCONGVIEC_XACNHANNHAN = "quanlycongviec/xac-nhan-nhanh";
        public const string QUANLYCONGVIEC_CAPNHATCONGVIECCON = "quanlycongviec/cap-nhat-cong-viec-con";
        public const string QUANLYCONGVIEC_CAPNHATTRUONGVIECCON = "quanlycongviec/cap-nhat-truong-viec-con"; // 02/12/2026 tự lưu 1 trường
        public const string QUANLYCONGVIEC_XOACONGVIECCON = "quanlycongviec/xoa-cong-viec-con";


        public const string QUANLYCONGVIEC_GETLUANCHUYENCONGVIEC = "quanlycongviec/get-luan-chuyen-cong-viec";
        public const string QUANLYCONGVIEC_GETTREELUANCHUYEN = "quanlycongviec/get-tree-luan-chuyen";
        public const string QUANLYCONGVIEC_GETCHITIETHOATDONGDUAN = "quanlycongviec/get-chi-tiet-hoat-dong-du-an";


        public const string QUANLYCONGVIEC_UPDATEKEHOACH = "quanlycongviec/update-ke-hoach"; //update ke hoach
        public const string QUANLYCONGVIEC_DELETE = "quanlycongviec/delete";
        public const string QUANLYCONGVIEC_DELETELIST = "quanlycongviec/delete-list";
        public const string QUANLYCONGVIEC_GETALLCOMBOBOX = "quanlycongviec/get-all-combo-box";

        public const string QUANLYCONGVIEC_GETALLCOMBOBOXWITHDUAN = "quanlycongviec/get-all-combo-box-with-du-an";
        public const string QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAI = "quanlycongviec/get-combo-box-trang-thai";
        public const string QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAIFROMDATE = "quanlycongviec/get-combo-box-trang-thai-from-date";
        public const string QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAINEW = "quanlycongviec/get-combo-box-trang-thai-new";
        public const string QUANLYCONGVIEC_GETCOMBOBOXBYUSERNAME = "quanlycongviec/get-combo-box-trang-thai-by-username";
        public const string QUANLYCONGVIEC_GETTONGSOCONGVIECTHEOUSER = "quanlycongviec/tong-so-cong-viec";
        public const string QUANLYCONGVIEC_GETTONGSOGIOCONG = "quanlycongviec/tong-so-gio-cong";
        public const string QUANLYCONGVIEC_GETCOMBOBOXBYCHITIETCV = "quanlycongviec/get-all-combo-box-chi-tiet-cong-viec";
        public const string GETEMPLOYEESUMMARY = "quanlycongviec/get-employee-summary";
        public const string GetEmployeePriorityTasks = "quanlycongviec/get-employee-priority-tasks";
        public const string GetEmployeeTrend = "quanlycongviec/get-employee-trend";
        public const string GetTeamRanking = "quanlycongviec/get-team-ranking";
        public const string GetManagerSummary = "quanlycongviec/get-manager-summary";
        public const string GetProjectHealth = "quanlycongviec/get-project-health";
        public const string GetWorkload = "quanlycongviec/get-work-load";
        public const string GetManagerAlerts = "quanlycongviec/get-manager-alerts";
        public const string GetThongKeSoGioCongRequestDefault = "quanlycongviec/get-thongkesogiocongrequest-default";
        public const string GetDanhSachCapDuoiDashboard = "quanlycongviec/get-danh-sach-cap-duoi-dashboard";


        public const string QUANLYCONGVIEC_GetTopbarAsync = "quanlycongviec/get-top-bar-async";
        public const string QUANLYCONGVIEC_TogglePinAsync = "quanlycongviec/toggle-pin-async";
        public const string QUANLYCONGVIEC_MarkReadAsync = "quanlycongviec/mark-read-async";
        public const string QUANLYCONGVIEC_SnoozeAsync = "quanlycongviec/snooze-async";
        public const string QUANLYCONGVIEC_GetAdvancedDashboardAsync = "quanlycongviec/get-advanced-dashboard-async";
        public const string QUANLYCONGVIEC_GetLoginReminderAsync = "quanlycongviec/get-login-reminder-async";


        public const string QUANLYCONGVIEC_GETKANBANBOARDASYNC = "quanlycongviec/get-kanban-board-async";
        public const string QUANLYCONGVIEC_MoveStatusMain = "quanlycongviec/move-status-main";
        public const string QUANLYCONGVIEC_MoveStatusDetail = "quanlycongviec/move-status-detail";
        public const string QUANLYCONGVIEC_GetCongViecForEditAsync = "quanlycongviec/Get-Cong-Viec-For-Edit-Async";
        public const string QUANLYCONGVIEC_GetLuanChuyenTreeAsync = "quanlycongviec/Get-Luan-Chuyen-Tree-Async";
        public const string QUANLYCONGVIEC_GetChiTietAsync = "quanlycongviec/Get-Chi-Tiet-Async";
        public const string QUANLYCONGVIEC_GetLoiAsync = "quanlycongviec/Get-Loi-Async";
        public const string QUANLYCONGVIEC_GetPhanHoiAsync = "quanlycongviec/Get-Phan-Hoi-Async";
        public const string QUANLYCONGVIEC_SaveCongViecAsync = "quanlycongviec/Save-Cong-Viec-Async";
        public const string QUANLYCONGVIEC_KetThucCongViecAsync = "quanlycongviec/ket-thuc-cong-viec-async";
        public const string QUANLYCONGVIEC_SaveChiTietAsync = "quanlycongviec/Save-Chi-Tiet-Async";
        public const string QUANLYCONGVIEC_SaveLoiAsync = "quanlycongviec/Save-Loi-Async";
        public const string QUANLYCONGVIEC_SavePhanHoiAsync = "quanlycongviec/Save-Phan-Hoi-Async";
        public const string QUANLYCONGVIEC_MoveTaskStatusAsync = "quanlycongviec/Move-Task-Status-Async";
        public const string QUANLYCONGVIEC_ApproveTaskAsync = "quanlycongviec/Approve-Task-Async";
        public const string QUANLYCONGVIEC_DuyetViecChiTietAsync = "quanlycongviec/duyet-viec-chi-tiet-async";
        public const string QUANLYCONGVIEC_XoaViecChiTietAsync = "quanlycongviec/xoa-viec-chi-tiet-async";
        public const string QUANLYCONGVIEC_XoaViecChinhAsync = "quanlycongviec/xoa-viec-chinh-async";
        public const string QUANLYCONGVIEC_CHUYENNGUOITEST = "quanlycongviec/chuyen-nguoi-test";

        public const string QUANLYCONGVIEC_SAVEKETQUATEST = "quanlycongviec/save-ket-qua-test";
        public const string QUANLYCONGVIEC_SAVEBAOCAOTESTLOI = "quanlycongviec/save-bao-cao-test-loi";
        public const string QUANLYCONGVIEC_PASSTEST = "quanlycongviec/pass-test";
        public const string QUANLYCONGVIEC_TRALOITEST = "quanlycongviec/tra-loi-test";
        public const string QUANLYCONGVIEC_GUITEST = "quanlycongviec/gui-test";
        public const string QUANLYCONGVIEC_BATDAUCONGVIEC = "quanlycongviec/bat-dau-cong-viec";
        public const string QUANLYCONGVIEC_GIAOVIEC = "quanlycongviec/giao-viec";
        public const string QUANLYCONGVIEC_MOLAICONGVIEC = "quanlycongviec/mo-lai-cong-viec";

        public const string QUANLYCONGVIEC_HOANTHANHVIECCHINH = "quanlycongviec/hoan-thanh-viec-chinh";



        public const string QUANLYCONGVIEC_GetBoardAsync = "quanlycongviec/get-board-async";
        public const string QUANLYCONGVIEC_GetUsersAsync = "quanlycongviec/get-users-async";
        public const string QUANLYCONGVIEC_GetTaskDetailAsync = "quanlycongviec/get-task-detail-async";
        public const string QUANLYCONGVIEC_CreateChiTietTaskAsync = "quanlycongviec/create-chi-tiet-task-async";
        public const string QUANLYCONGVIEC_UpdateStatusAsync = "quanlycongviec/update-status-async";

        public const string QUANLYCONGVIEC_GetCurrentUserCongViec = "quanlycongviec/get-current-user-cong-viec";
        public const string QUANLYCONGVIEC_CAPNHATFIX = "quanlycongviec/cap-nhat-fix";
        public const string QUANLYCONGVIEC_GUILAITEST = "quanlycongviec/gui-lai-test";
        public const string QUANLYCONGVIEC_MOVESTATUS = "quanlycongviec/move-status";
        public const string QUANLYCONGVIEC_MOVESTATUSLOI = "quanlycongviec/move-status-loi";
        public const string QUANLYCONGVIEC_GETFIXINFO = "quanlycongviec/get-fix-info";

        public const string QUANLYCONGVIEC_GET_HOVER_PREVIEW = "quanlycongviec/get-hover-preview";
        public const string QUANLYCONGVIEC_GET_LICHSU_TONGHOP = "quanlycongviec/get-lichsu-tonghop";







        public const string GETTHONGTINCONGVIECSAUCUNG = "quanlycongviec/get-thong-tin-Cong-viec-sau-cung";

        public const string QUANLYCONGVIEC_GETLIST_PHANVIEC_DUAN = "quanlycongviec/get-list-phan-viec-du-an";


        public const string QUANLYCONGVIEC_GETLISTBAOCAO = "quanlycongviec/get-list-bao-cao";
        public const string QUANLYCONGVIEC_GETLISTBAOCAOCHITIET = "quanlycongviec/get-list-bao-cao-chi-tiet";
        public const string QUANLYCONGVIEC_GETTHONGTINFROMDOITUONG = "quanlycongviec/get-thong-tin-from-doi-tuong";
        public const string QUANLYCONGVIEC_GETBYPOSTFROMKEHOACH = "quanlycongviec/get-by-post-from-ke-hoach";
        public const string QUANLYCONGVIEC_GETLISTCONGVIECLAPKEHOACH = "quanlycongviec/get-list-cong-viec-lap-ke-hoach";
        public const string QUANLYCONGVIEC_GETLISTBUOCTHUCHIEN = "quanlycongviec/get-list-buoc-thuc-hien";

        public const string QUANLYCONGVIEC_GET_DASHBOARD = "quanlycongviec/get-dashboard";


        public const string QUANLYCONGVIEC_GET_DUANTHAMGIA = "quanlycongviec/get-duan-thamgia";
        public const string QUANLYCONGVIEC_GET_DUANCHITIETTHAMGIA = "quanlycongviec/get-chitietduan-thamgia";


        public const string QUANLYCONGVIEC_GET_NHACVIEC_DUKIEN = "quanlycongviec/get-nhacviec-dukien";
        public const string QUANLYCONGVIEC_DANHDAU_NHACVIEC_DAXEM = "quanlycongviec/get-nhacviec-daxem";
        public const string QUANLYCONGVIEC_GETTEPCONGVIECDUAN = "quanlycongviec/get-tep-congviecduan";

        public const string QUANLYCONGVIEC_GET_CONGVIECCANHAN_VIEWMODEL = "quanlycongviec/get-canhan-viewmodel";
        public const string QUANLYCONGVIEC_GET_CONGVIECCANHAN_DASHBOARD = "quanlycongviec/get-canhan-dashboard";

        public const string QUANLYCONGVIEC_GET_LIST_NHANSUCHAMCONG = "quanlycongviec/get-list-nhansuchamcong";



        // PHAN HOI
        public const string CONGVIEC_PHANHOI_GETLIST = "phanhoi_congviec/get-list";
        public const string CONGVIEC_PHANHOI_INSERT = "phanhoi_congviec/insert";
        public const string CONGVIEC_PHANHOI_GETBYID = "phanhoi_congviec/get-by-id";
        public const string CONGVIEC_PHANHOI_DELETE = "phanhoi_congviec/delete";
        public const string CONGVIEC_PHANHOI_UPDATE = "phanhoi_congviec/update";
        //QUANLYCONGVIEC_CHITIET
        public const string QUANLICONGVIEC_CHITIET_GETLIST = "quanlicongviecchitiet/get-list";
        public const string QUANLICONGVIEC_CHITIET_GETBYPOST = "quanlicongviecchitiet/get-by-post";
        public const string QUANLICONGVIEC_CHITIET_UPDATE = "quanlicongviecchitiet/update";
        //QUANLYCONGVIEC_LOI
        public const string QUANLYCONGVIEC_LOI_GETLISTTESTLOI_THONGKE = "QuanLyCongViec_Loi_Test/get-list-test-loi-thong-ke";
        public const string QUANLYCONGVIEC_LOI_GETLIST_THONGKE = "quanlycongviec_loi/get-list-loi-thong-ke";
        public const string QUANLYCONGVIEC_LOI_GETLIST = "quanlycongviec_loi/get-list";
        public const string QUANLYCONGVIEC_LOI_GETLISTDUYETCONGVIECLOI = "quanlycongviec_loi/get-list-duyet-cong-viec-loi";
        public const string QUANLYCONGVIEC_LOI_GETBYID = "quanlycongviec_loi/get-by-id";
        public const string QUANLYCONGVIEC_LOI_GETBYPOST = "quanlycongviec_loi/get-by-post";
        public const string QUANLYCONGVIEC_LOI_INSERT = "quanlycongviec_loi/insert";
        public const string QUANLYCONGVIEC_LOI_UPDATE = "quanlycongviec_loi/update";

        public const string QUANLYCONGVIEC_LOI_DELETE = "quanlycongviec_loi/delete";
        public const string QUANLYCONGVIEC_LOI_DELETELIST = "quanlycongviec_loi/delete-list";
        public const string QUANLYCONGVIEC_LOI_CAPNHATCONGVIECLOI = "quanlycongviec_loi/cap-nhat-cong-viec-loi";
        public const string QUANLYCONGVIEC_LOI_PHEDUYETCONGVIECTESTLOI = "quanlycongviec_loi/phe-duyet-cong-viec-test-loi";
        // LICH SU CONG VIEC
        public const string QUANLYCONGVIEC_LICHSUCONGVIEC = "lichsucongviec/get-list";

        //TRANG THAI CONG VIEC
        public const string TRANGTHAICONGVIEC_GETLISTCONGVIEC = "trangthaicongviec/get-list-cong-viec";
        public const string TRANGTHAICONGVIEC_GETLISTTRANGTHAICONGVIEC = "trangthaicongviec/get-list-trang-thai";
        public const string TRANGTHAICONGVIEC_UPDATETRANGTHAICONGVIEC = "trangthaicongviec/update";
        public const string TRANGTHAICONGVIEC_CHECKROLE = "trangthaicongviec/check-role";
        public const string TRANGTHAICONGVIEC_GETBYID = "trangthaicongviec/get-by-id";
        public const string TRANGTHAICONGVIEC_UPDATECONGVIEC = "trangthaicongviec/update-congviec";

        //QUANLYDUAN
        public const string QUANLYDUAN_QUYTRINH = "quanlyduan/quy-trinh";
        public const string QUANLYDUAN_QUYTRINHMAU = "quanlyduan/quy-trinh-mau";
        public const string QUANLYDUAN_LUUQUYTRINH = "quanlyduan/luu-quy-trinh";
        public const string QUANLYDUAN_LUUMAUQUYTRINH = "quanlyduan/luu-mau-quy-trinh";
        public const string QUANLYDUAN_QUYTRINHTONGHOP = "quanlyduan/quy-trinh-tong-hop";
        public const string QUANLYDUAN_APDUNGQUYTRINH = "quanlyduan/ap-dung-quy-trinh";

        //THEODOIDUAN
        public const string THEODOIDUAN_PHUONGAN = "theodoiduan/phuong-an";
        public const string THEODOIDUAN_CHIPHICACDUAN = "theodoiduan/chi-phi-cac-du-an";
        public const string THEODOIDUAN_SODO = "theodoiduan/so-do";
        public const string THEODOIDUAN_CHIPHICONGKHAI = "theodoiduan/chi-phi-cong-khai";
        public const string THEODOIDUAN_CHIPHIDUAN = "theodoiduan/chi-phi-du-an";
        public const string QUANLYDUAN_CHIPHICACDUAN = "quanlyduan/chi-phi-cac-du-an";
        public const string QUANLYDUAN_CHIPHIDUAN = "quanlyduan/chi-phi-du-an";
        public const string THEODOIDUAN_CAUHINHHOPDONG = "theodoiduan/cau-hinh-hop-dong";
        public const string THEODOIDUAN_LUUCAUHINH = "theodoiduan/luu-cau-hinh";
        public const string QUANLYDUAN_CAUHINHHOPDONG = "quanlyduan/cau-hinh-hop-dong";
        public const string QUANLYDUAN_LUUCAUHINH = "quanlyduan/luu-cau-hinh";
        public const string THEODOIDUAN_QUYTRINH = "theodoiduan/quy-trinh";
        public const string THEODOIDUAN_QUYTRINHMAU = "theodoiduan/quy-trinh-mau";
        public const string THEODOIDUAN_BANDOCHUDAUTU = "theodoiduan/ban-do-chu-dau-tu";
        public const string THEODOIDUAN_LUUTOADOCHUDAUTU = "theodoiduan/luu-toa-do-chu-dau-tu";
        public const string THEODOIDUAN_QUYTRINHTONGHOP = "theodoiduan/quy-trinh-tong-hop";
        public const string THEODOIDUAN_LUUQUYTRINH = "theodoiduan/luu-quy-trinh";
        public const string THEODOIDUAN_LUUMAUQUYTRINH = "theodoiduan/luu-mau-quy-trinh";
        public const string THEODOIDUAN_APDUNGQUYTRINH = "theodoiduan/ap-dung-quy-trinh";
        public const string QUANLYDUAN_KEHOACHDULIEU = "quanlyduan/ke-hoach-du-lieu";
        public const string QUANLYDUAN_LUUKEHOACH = "quanlyduan/luu-ke-hoach";
        public const string QUANLYDUAN_DEMTEP = "quanlyduan/dem-tep";
        public const string QUANLYDUAN_KEHOACHDOCTEP = "quanlyduan/ke-hoach-doc-tep";
        public const string QUANLYDUAN_VITRI = "quanlyduan/vi-tri";
        public const string QUANLYDUAN_BANDOCHUDAUTU = "quanlyduan/ban-do-chu-dau-tu";
        public const string QUANLYDUAN_LUUTOADOCHUDAUTU = "quanlyduan/luu-toa-do-chu-dau-tu";
        public const string QUANLYDUAN_VITRITHONGKE = "quanlyduan/vi-tri-thong-ke";
        public const string QUANLYDUAN_TEPTATCA = "quanlyduan/tep-tat-ca";
        public const string THEODOIDUAN_HOSO = "theodoiduan/ho-so";
        public const string THEODOIDUAN_HOSOTONGHOP = "theodoiduan/ho-so-tong-hop";
        public const string THEODOIDUAN_APDUNGHOSO = "theodoiduan/ap-dung-ho-so";
        public const string THEODOIDUAN_BOHOSO = "theodoiduan/bo-ho-so";
        public const string THEODOIDUAN_LUUTEPHOSO = "theodoiduan/luu-tep-ho-so";
        public const string THEODOIDUAN_XOATEPHOSO = "theodoiduan/xoa-tep-ho-so";
        public const string THEODOIDUAN_HOSOMAU = "theodoiduan/ho-so-mau";
        public const string THEODOIDUAN_LUUHOSOMAU = "theodoiduan/luu-ho-so-mau";
        public const string THEODOIDUAN_HOSOMAU_PHIENBAN = "theodoiduan/ho-so-mau-phien-ban";
        public const string THEODOIDUAN_HOSOMAU_KHOIPHUC = "theodoiduan/ho-so-mau-khoi-phuc";
        public const string THEODOIDUAN_XOAHOSOMAU = "theodoiduan/xoa-ho-so-mau";
        public const string THEODOIDUAN_TAOMAUGOIY = "theodoiduan/tao-mau-goi-y";

        //QUANLYDUAN quy trình, phương án
        public const string QUANLYDUAN_PHUONGAN = "quanlyduan/phuong-an";
        public const string QUANLYDUAN_GETLIST = "quanlyduan/get-list";
        public const string QUANLYDUAN_BAOCAO_CAUHINH = "quanlyduan/bao-cao-cau-hinh";   // 09/12: người báo cáo định kỳ + lịch nhắc theo dự án
        public const string QUANLYDUAN_GETLISTLAPKEHOACH = "quanlyduan/get-list-lap-ke-hoach";
        public const string QUANLYDUAN_GETLIST_CONGVIEC_DUAN_FROM_BUOC = "quanlyduan/get-list-cong-viec-du-an-from-buoc";
        public const string QUANLYDUAN_GETLIST_BUOC = "quanlyduan/get-list-buoc-by-id";
        public const string QUANLYDUAN_GETLIST_DUAN_THEOBUOC = "quanlyduan/get-list-du-an-trang-thai";
        public const string QUANLYDUAN_GETLIST_BUOC_DUAN = "quanlyduan/get-list-buoc-du-an";
        public const string QUANLYDUAN_GETBYID = "quanlyduan/get-by-id";

        public const string QUANLYDUAN_GETLIST_FOLLDER_DUAN = "quanlyduan/getlistfolderduan";
        public const string QUANLYDUAN_GETLIST_FOLLDER_GROUP = "quanlyduan/get-list-folder-group";
        public const string QUANLYDUAN_GETLIST_FOLLDER_CONGVIEC = "quanlyduan/get-list-folder-cong-viec";
        public const string QUANLYDUAN_GETLIST_FOLLDER_FILE = "quanlyduan/get-list-folder-file";

        public const string QUANLYDUAN_GETBYPOST = "quanlyduan/get-by-post";
        public const string QUANLYDUAN_INSERT = "quanlyduan/insert";
        public const string QUANLYDUAN_InsertAddNew = "quanlyduan/Insert-Add-New-Du-An";
        public const string QUANLYDUAN_UPDATE = "quanlyduan/update";
        public const string QUANLYDUAN_UpdateNhanSuDuAn = "quanlyduan/update-nhan-su-du-an";
        public const string QUANLYDUAN_NGUOITHAMGIA_CHITIET = "quanlyduan/nguoithamgia-chitiet";
        public const string QUANLYDUAN_NHATKY_THAOTAC = "quanlyduan/nhatky-thaotac";   // 10/12: nhật ký thao tác dự án (thêm / sửa HĐ / đổi trạng thái / đóng / xoá)
        public const string QUANLYDUAN_VAITRO_DANHMUC = "quanlyduan/vaitro-danhmuc";
        public const string QUANLYDUAN_DELETE = "quanlyduan/delete";
        public const string QUANLYDUAN_DELETELIST = "quanlyduan/delete-list";
        public const string QUANLYDUAN_KIEMTRAXOA = "quanlyduan/kiem-tra-xoa";
        public const string QUANLYDUAN_CHUTRIMA = "quanlyduan/chutri-ma";   // 12/12/2026 «Quyền người chủ trì» admin phân công (mã bit)
        public const string QUANLYDUAN_CHUTRICUATOI = "quanlyduan/chutri-cua-toi";   // 07/12/2026 người chủ trì toàn quyền dự án mình chủ trì
        public const string QUANLYDUAN_SUADUOCCUATOI = "quanlyduan/sua-duoc-cua-toi";   // 10/12/2026 dự án được sửa theo vai trò: chủ trì ∪ quản lý chấm công
        public const string QUANLYDUAN_COVAODSCHUTRI = "quanlyduan/co-vao-ds-chutri";   // 08/12/2026 (A2) vào danh sách theo vai trò: chủ trì ∪ quản lý chấm công
        public const string QUANLYDUAN_GETALLCOMBOBOX = "quanlyduan/get-all-combo-box";
        public const string QUANLYDUAN_GETALLCOMBOBOX_CONGVIEC = "quanlyduan/get-all-combo-box-congviec";
        public const string QUANLYDUAN_GETTONGDUANTHEOTUNGIAIDOAN = "quanlyduan/get-tong-du-an";
        public const string QUANLYDUAN_GETLIST_DUAN = "quanlyduan/get-list-du-an";
        public const string QUANLYDUAN_GETCHUDAUTU = "quanlyduan/get-chu-dau-tu";
        public const string QUANLYDUAN_GETNGUOICHUTRI = "quanlyduan/get-nguoi-chu-tri";
        public const string QUANLYDUAN_GETALLCOMBOBOXBYCURRENTUSER = "quanlyduan/get-all-combo-box-by-current-user";
        public const string QUANLYDUAN_GETGIOCONGTHEOVITRIVIECLAM = "quanlyduan/get-gio-cong-theo-vi-tri-viec-lam";
        public const string QUANLYDUAN_GETTHONGKETRANGTHAIDUAN = "quanlyduan/get-thong-ke-trang-thai-duan";

        public const string QUANLYDUAN_GETTIMELINEGIAIDOAN = "quanlyduan/get-time-line-giai-doan";

        public const string QUANLYDUAN_GETPROJECTCARDDTO = "quanlyduan/get-all-project-card-dto";
        public const string QUANLYDUAN_GETPROJECTCARDCOUNTS = "quanlyduan/get-all-project-card-counts";
        public const string QUANLYDUAN_GETBOARDTIMELINE = "quanlyduan/get-board-time-line";
        public const string QUANLYDUAN_GETTIMELINEGROUPNGAY = "quanlyduan/get-time-line-group-ngay";
        public const string QUANLYDUAN_GETTIMELINEGROUPNGAYDETAIL = "quanlyduan/get-time-line-group-ngay-detail";
        public const string QUANLYDUAN_GETTIMELINEGROUPNGAYALLDETAIL = "quanlyduan/get-time-line-group-ngay-all-detail";



        public const string QUANLYDUAN_GETCONGVIECSTATUSOPTIONDUAN = "quanlyduan/get-cong-viec-status-options-du-an";
        public const string QUANLYDUAN_GETCONGVIECSTATUSOPTIONDUANLISTCONGVIEC = "quanlyduan/get-cong-viec-status-options-du-an-list-cong-viec";
        public const string QUANLYDUAN_GETALLNAMDUAN = "quanlyduan/get-all-nam-du-an";
        public const string QUANLYDUAN_GETALLNGUOICHUTRI = "quanlyduan/get-all-nguoi-chu-tri";
        public const string QUANLYDUAN_GETLISTUSERTHAMGIADUAN = "quanlyduan/get-list-user-tham-gia-du-an";



        public const string QUANLYDUAN_GETPROJECTINFOASYNC = "quanlyduan/get-project-info-async";
        public const string QUANLYDUAN_GETSUMMARYASYNC = "quanlyduan/get-summary-async";
        public const string QUANLYDUAN_GETSTAGEKPISASYNC = "quanlyduan/get-stage-Kpis-async";
        public const string QUANLYDUAN_GETTASKLISTASYNC = "quanlyduan/get-task-list-async";
        public const string QUANLYDUAN_GETTASKDETAILSASYNC = "quanlyduan/get-task-details-async";
        public const string QUANLYDUAN_GETDASHBOARDASYNC = "quanlyduan/get-dashboard-async";
        public const string QUANLYDUAN_GetAnalyticsDashboardAsync = "quanlyduan/get-analytics-dashboard-async";



        public const string QUANLYDUAN_GetOverviewAsync = "quanlyduan/get-overview-async";
        public const string QUANLYDUAN_GetProjectsAsync = "quanlyduan/get-projects-async";
        public const string QUANLYDUAN_GetStagesAsync = "quanlyduan/get-stages-async";
        public const string QUANLYDUAN_GetMembersAsync = "quanlyduan/get-members-async";
        public const string QUANLYDUAN_GetRisksAsync = "quanlyduan/get-risks-async";
        public const string QUANLYDUAN_GetTrendsAsync = "quanlyduan/get-trends-async";


        public const string QUANLYDUAN_GETEXT = "quanlyduan/get-getext";
        public const string QUANLYDUAN_SAVEEXT = "quanlyduan/get-saveext";
        public const string QUANLYDUAN_DELETEEXT = "quanlyduan/get-deleteext";
        public const string QUANLYDUAN_VEREXT = "quanlyduan/get-verext";

        public const string QUANLYDUAN_GET_DASHBOARD_NHANSU = "quanlyduan/get-dashboard-nhansu";
        public const string QUANLYDUAN_GETALLCOMBOBOX_TRANGTHAI = "quanlyduan/get-all-trang-thai-combobox";




        //QUANLYDUAN_QUAHAN
        public const string QUANLYDUAN_QUAHAN_GETLIST = "quanlyduan_quahan/get-list";
        public const string QUANLYDUAN_QUAHAN_GETBYID = "quanlyduan_quahan/get-by-id";
        public const string QUANLYDUAN_QUAHAN_GETBYPOST = "quanlyduan_quahan/get-by-post";
        public const string QUANLYDUAN_QUAHAN_INSERT = "quanlyduan_quahan/insert";
        public const string QUANLYDUAN_QUAHAN_UPDATE = "quanlyduan_quahan/update";
        public const string QUANLYDUAN_QUAHAN_DELETE = "quanlyduan_quahan/delete";
        public const string QUANLYDUAN_QUAHAN_DELETELIST = "quanlyduan_quahan/delete-list";
        public const string QUANLYDUAN_QUAHAN_GETALLCOMBOBOX = "quanlyduan_quahan/get-all-combo-box";
        public const string QUANLYDUAN_QUAHAN_GETTONGDUANTHEOTUNGIAIDOAN = "quanlyduan/get-tong-du-an";

        // CHI PHÍ DỰ ÁN
        public const string QUANLYDUAN_CHIPHIDUAN_GETDUANBYID = "chiphiduan/get-du-an-by-id";
        public const string QUANLYDUAN_CHIPHIDUAN_GETDUANBYID_NEW = "chiphiduan/get-du-an-by-id-new";
        public const string QUANLYDUAN_CHIPHIDUAN_GETCOMBOBOX_DADUYET = "chiphiduan/get-combo-box-du-an-da-duyet";
        public const string QUANLYDUAN_CHIPHIDUAN_EXPORT_NEW = "chiphiduan/export-new";
        public const string QUANLYDUAN_CHIPHIDUAN_GETLIST = "chiphiduan/get-list";
        public const string QUANLYDUAN_CHIPHIDUAN_CAPNHAT = "chiphiduan/cap-nhat-chi-phi";
        public const string QUANLYDUAN_CHIPHIDUAN_TUCHI_GETLIST = "chiphiduan/tu-chi/get-list";
        public const string QUANLYDUAN_CHIPHIDUAN_TUCHI_GETBYPOST = "chiphiduan/tu-chi/get-by-post";
        public const string QUANLYDUAN_CHIPHIDUAN_TUCHI_INSERT = "chiphiduan/tu-chi/insert";
        public const string QUANLYDUAN_CHIPHIDUAN_TUCHI_UPDATE = "chiphiduan/tu-chi/update";
        public const string QUANLYDUAN_CHIPHIDUAN_TUCHI_DELETE = "chiphiduan/tu-chi/delete-list";

        // QLDA 360 Phase 2 - ĐẤU THẦU & HỢP ĐỒNG (BE: api/DauThauHopDong/...)
        public const string DAUTHAU_LOAIHOPDONG = "dauthauhopdong/loai-hop-dong";
        public const string DAUTHAU_GOITHAU_GETLIST = "dauthauhopdong/goithau/get-list";
        public const string DAUTHAU_GOITHAU_SAVE = "dauthauhopdong/goithau/save";
        public const string DAUTHAU_GOITHAU_DELETE = "dauthauhopdong/goithau/delete";
        public const string DAUTHAU_HOPDONG_GETLIST = "dauthauhopdong/hopdong/get-list";
        public const string DAUTHAU_GOITHAU_GETALL = "dauthauhopdong/goithau/get-all";   // 04/12 màn Quản lý gói thầu
        public const string DAUTHAU_HOPDONG_GETALL = "dauthauhopdong/hopdong/get-all";   // 04/12 màn Quản lý hợp đồng
        public const string DAUTHAU_HOPDONG_SAVE = "dauthauhopdong/hopdong/save";
        public const string DAUTHAU_HOPDONG_DELETE = "dauthauhopdong/hopdong/delete";
        public const string DAUTHAU_PHULUC_GETLIST = "dauthauhopdong/phuluc/get-list";
        public const string DAUTHAU_PHULUC_SAVE = "dauthauhopdong/phuluc/save";
        public const string DAUTHAU_PHULUC_DELETE = "dauthauhopdong/phuluc/delete";
        public const string DAUTHAU_DOTTT_GETLIST = "dauthauhopdong/dotthanhtoan/get-list";
        public const string DAUTHAU_DOTTT_SAVE = "dauthauhopdong/dotthanhtoan/save";
        public const string DAUTHAU_DOTTT_DELETE = "dauthauhopdong/dotthanhtoan/delete";
        public const string DAUTHAU_DOTTT_THEODUAN = "dauthauhopdong/dotthanhtoan/theo-du-an";
        public const string DAUTHAU_HOPDONG_LAPDOTTM = "dauthauhopdong/hopdong/lap-dot-tm";

        // DASHBOARD TÀI CHÍNH DỰ ÁN (view vw_DUAN_TAICHINH)
        public const string DASHBOARD_TAICHINH_GETALL = "dashboardtaichinh/get-all";

        // DỰ TOÁN / BOQ (Phase 3)
        public const string DUTOAN_GETLIST = "dutoan/dutoan/get-list";
        public const string DUTOAN_SAVE = "dutoan/dutoan/save";
        public const string DUTOAN_DELETE = "dutoan/dutoan/delete";
        public const string DUTOAN_HANGMUC_GETLIST = "dutoan/hangmuc/get-list";
        public const string DUTOAN_HANGMUC_SAVE = "dutoan/hangmuc/save";
        public const string DUTOAN_HANGMUC_DELETE = "dutoan/hangmuc/delete";

        // NGHIỆM THU KHỐI LƯỢNG + CHI TIẾT (Phase 3)
        public const string NGHIEMTHU_GETLIST = "nghiemthu/nghiemthu/get-list";
        public const string NGHIEMTHU_SAVE = "nghiemthu/nghiemthu/save";
        public const string NGHIEMTHU_DELETE = "nghiemthu/nghiemthu/delete";
        public const string NGHIEMTHU_CHITIET_GETLIST = "nghiemthu/chitiet/get-list";
        public const string NGHIEMTHU_CHITIET_SAVE = "nghiemthu/chitiet/save";
        public const string NGHIEMTHU_CHITIET_DELETE = "nghiemthu/chitiet/delete";

        // KẾ HOẠCH VỐN + GIẢI NGÂN (Phase 3)
        public const string KEHOACHVON_GETLIST = "kehoachvon/kehoachvon/get-list";
        public const string KEHOACHVON_SAVE = "kehoachvon/kehoachvon/save";
        public const string KEHOACHVON_DELETE = "kehoachvon/kehoachvon/delete";
        public const string GIAINGAN_GETLIST = "kehoachvon/giaingan/get-list";
        public const string GIAINGAN_SAVE = "kehoachvon/giaingan/save";
        public const string GIAINGAN_DELETE = "kehoachvon/giaingan/delete";

        // TIẾN ĐỘ / GANTT + PHỤ THUỘC (Phase 4)
        public const string TIENDO_GETLIST = "tiendogantt/tiendo/get-list";
        public const string TIENDO_SAVE = "tiendogantt/tiendo/save";
        public const string TIENDO_DELETE = "tiendogantt/tiendo/delete";
        public const string TIENDO_PHUTHUOC_GETLIST = "tiendogantt/phuthuoc/get-list";
        public const string TIENDO_PHUTHUOC_SAVE = "tiendogantt/phuthuoc/save";
        public const string TIENDO_PHUTHUOC_DELETE = "tiendogantt/phuthuoc/delete";

        // HỒ SƠ PHÁP LÝ + NHẬT KÝ + RỦI RO (Phase 5)
        public const string HOSOPHAPLY_GETLIST = "hosoruiro/hoso/get-list";
        public const string HOSOPHAPLY_SAVE = "hosoruiro/hoso/save";
        public const string HOSOPHAPLY_DELETE = "hosoruiro/hoso/delete";
        public const string NHATKY_GETLIST = "hosoruiro/nhatky/get-list";
        public const string NHATKY_SAVE = "hosoruiro/nhatky/save";
        public const string NHATKY_DELETE = "hosoruiro/nhatky/delete";
        public const string RUIRO_GETLIST = "hosoruiro/ruiro/get-list";
        public const string RUIRO_SAVE = "hosoruiro/ruiro/save";
        public const string RUIRO_DELETE = "hosoruiro/ruiro/delete";

        // ĐÍNH KÈM DÙNG CHUNG (polymorphic RefId/RefType) - Phase 7
        public const string DINHKEM_GETLIST = "dinhkem/get-list";
        public const string DINHKEM_SAVE = "dinhkem/save";
        public const string DINHKEM_DELETE = "dinhkem/delete";

        // DANGKYLICHCONGTAC
        public const string DANGKYLICHCONGTAC_GETALLFORCOMBOBOX = "dangkylichcongtac/get-all-combobox";
        public const string DANGKYLICHCONGTAC_GETLIST = "dangkylichcongtac/get-list";
        public const string DANGKYLICHCONGTAC_GETBYID = "dangkylichcongtac/get-by-id";
        public const string DANGKYLICHCONGTAC_GETBYPOST = "dangkylichcongtac/get-by-post";
        public const string DANGKYLICHCONGTAC_INSERT = "dangkylichcongtac/insert";
        public const string DANGKYLICHCONGTAC_UPDATE = "dangkylichcongtac/update";
        public const string DANGKYLICHCONGTAC_DELETE = "dangkylichcongtac/delete";
        public const string DANGKYLICHCONGTAC_DELETELIST = "dangkylichcongtac/delete-list";
        // DANGKYLICHCONGTAC_THANHPHAN
        public const string DANGKYLICHCONGTAC_THANHPHAN_GETALLFORCOMBOBOX = "DANGKYLICHCONGTAC_THANHPHAN/get-all-combobox";

        public const string DANGKYLICHCONGTAC_THANHPHAN_GETLIST = "DANGKYLICHCONGTAC_THANHPHAN/get-list";
        public const string DANGKYLICHCONGTAC_THANHPHAN_GETBYID = "DANGKYLICHCONGTAC_THANHPHAN/get-by-id";
        public const string DANGKYLICHCONGTAC_THANHPHAN_GETBYPOST = "DANGKYLICHCONGTAC_THANHPHAN/get-by-post";
        public const string DANGKYLICHCONGTACTHANHPHAN_INSERT = "DANGKYLICHCONGTAC_THANHPHAN/insert";
        public const string DANGKYLICHCONGTAC_THANHPHAN_UPDATE = "DANGKYLICHCONGTAC_THANHPHAN/update";
        public const string DANGKYLICHCONGTAC_THANHPHAN_DELETE = "DANGKYLICHCONGTAC_THANHPHAN/delete";
        public const string DANGKYLICHCONGTAC_THANHPHAN_DELETELIST = "DANGKYLICHCONGTAC_THANHPHAN/delete-list";

        //HOSODUAN
        public const string HOSODUAN_GETLIST = "hosoduan/get-list";
        public const string HOSODUAN_GETBYID = "hosoduan/get-by-id";
        public const string HOSODUAN_GETBYPOST = "hosoduan/get-by-post";
        public const string HOSODUAN_INSERT = "hosoduan/insert";
        public const string HOSODUAN_UPDATE = "hosoduan/update";
        public const string HOSODUAN_DELETE = "hosoduan/delete";
        public const string HOSODUAN_DELETELIST = "hosoduan/delete-list";
        public const string HOSODUAN_TEPDINHKEM_GETLIST = "hosoduan/get-list-tep-dinh-kem";
        public const string HOSODUAN_TEPDINHKEM_INSERT = "hosoduan/insert-tep-dinh-kem";
        public const string HOSODUAN_TEPDINHKEM_UPDATE = "hosoduan/update-tep-dinh-kem";
        public const string HOSODUAN_TEPDINHKEM_DELETELIST = "hosoduan/delete-list-tep-dinh-kem";
        public const string HOSODUAN_TEPDINHKEM_EXPORT = "hosoduan/export-tep-dinh-kem";

        // NỘI DUNG YÊU CẦU
        public const string NOIDUNGYEUCAU_GETLIST = "noidungyeucau/get-list";
        public const string NOIDUNGYEUCAU_GETBYID = "noidungyeucau/get-by-id";
        public const string NOIDUNGYEUCAU_GETBYPOST = "noidungyeucau/get-by-post";
        public const string NOIDUNGYEUCAU_INSERT = "noidungyeucau/insert";
        public const string NOIDUNGYEUCAU_UPDATE = "noidungyeucau/update";
        public const string NOIDUNGYEUCAU_DELETELIST = "noidungyeucau/delete-list";
        public const string NOIDUNGYEUCAU_GETALLDOUUTIENFORCOMBOBOX = "noidungyeucau/get-all-do-uu-tien-combobox";
        public const string NOIDUNGYEUCAU_GETALLTINHTRANGFORCOMBOBOX = "noidungyeucau/get-all-tinh-trang-combobox";
        public const string NOIDUNGYEUCAU_GETALLPHANHEFORCOMBOBOX = "noidungyeucau/get-all-phan-he-combobox";
        public const string NOIDUNGYEUCAU_GETALLPHONGBANFORCOMBOBOX = "noidungyeucau/get-all-phong-ban-combobox";


        //KIEMTRADIEUKIENTRIENKHAI
        //THANHPHANTHAMGIA
        public const string THANHPHANTHAMGIA_GETLIST = "ThanhPhanThamGia/get-list-paging";
        public const string THANHPHANTHAMGIA_GETBYID = "ThanhPhanThamGia/get-by-id";
        public const string THANHPHANTHAMGIA_GETBYPOST = "ThanhPhanThamGia/get-by-post";
        public const string THANHPHANTHAMGIA_INSERT = "ThanhPhanThamGia/insert";
        public const string THANHPHANTHAMGIA_UPDATE = "ThanhPhanThamGia/update";
        public const string THANHPHANTHAMGIA_DELETE_LIST = "ThanhPhanThamGia/delete-list";

        //DIEUKIENTRIENKHAI
        public const string QUANLYDUAN_DIEUKIENTRIENKHAI_GETLIST = "QuanLyDuAn_DieuKienTrienKhai/get-list-paging";
        public const string QUANLYDUAN_DIEUKIENTRIENKHAI_INSERT = "QuanLyDuAn_DieuKienTrienKhai/insert";
        public const string QUANLYDUAN_DIEUKIENTRIENKHAI_UPDATE = "QuanLyDuAn_DieuKienTrienKhai/update";
        public const string QUANLYDUAN_DIEUKIENTRIENKHAI_DELETE_LIST = "QuanLyDuAn_DieuKienTrienKhai/delete-list";

        //NANGLUCNHATHAU_DOITUONGKIEMTRA
        public const string NANGLUCNHATHAU_DOITUONGKIEMTRA_GETLIST = "NangLucNhaThau_DoiTuongKiemTra/get-list-paging";
        public const string NANGLUCNHATHAU_DOITUONGKIEMTRA_INSERT = "NangLucNhaThau_DoiTuongKiemTra/insert";
        public const string NANGLUCNHATHAU_DOITUONGKIEMTRA_UPDATE = "NangLucNhaThau_DoiTuongKiemTra/update";
        public const string NANGLUCNHATHAU_DOITUONGKIEMTRA_DELETE_LIST = "NangLucNhaThau_DoiTuongKiemTra/delete-list";

        //VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA
        public const string VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA_GETLIST = "VatTuThietBiPhanMem_DoiTuongKiemTra/get-list-paging";
        public const string VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA_INSERT = "VatTuThietBiPhanMem_DoiTuongKiemTra/insert";
        public const string VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA_UPDATE = "VatTuThietBiPhanMem_DoiTuongKiemTra/update";
        public const string VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA_DELETE_LIST = "VatTuThietBiPhanMem_DoiTuongKiemTra/delete-list";

        // HỒ SƠ KỸ THUẬT
        public const string HOSOKYTHUAT_EXPORT_ZIP = "hosokythuat/export-zip";

        //BB Kiểm PHẦN MỀM NỘI BỘ - Đối tượng kiểm tra
        public const string BBKIEMPHANMEM_DOITUONGKIEMTRA_GETLIST = "BBKiemPhanMem_DoiTuongKiemTra/get-list-paging";
        public const string BBKIEMPHANMEM_DOITUONGKIEMTRA_INSERT = "BBKiemPhanMem_DoiTuongKiemTra/insert";
        public const string BBKIEMPHANMEM_DOITUONGKIEMTRA_UPDATE = "BBKiemPhanMem_DoiTuongKiemTra/update";
        public const string BBKIEMPHANMEM_DOITUONGKIEMTRA_DELETE_LIST = "BBKiemPhanMem_DoiTuongKiemTra/delete-list";

        // Kế Hoạch Vận Hành Thử Nghiệm - Quyết Định Nghị Định
        public const string KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_GETLIST = "KeHoachVanHanh_QuyetDinhNghiDinh/get-list-paging";
        public const string KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_INSERT = "KeHoachVanHanh_QuyetDinhNghiDinh/insert";
        public const string KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_UPDATE = "KeHoachVanHanh_QuyetDinhNghiDinh/update";
        public const string KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_DELETE_LIST = "KeHoachVanHanh_QuyetDinhNghiDinh/delete-list";

        // Kịch bản vận hành thử nghiệm - Kế hoạch hợp đồng
        public const string KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG_GETLIST = "KichBanVanHanhThuNghiem_KeHoachHopDong/get-list-paging";
        public const string KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG_INSERT = "KichBanVanHanhThuNghiem_KeHoachHopDong/insert";
        public const string KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG_UPDATE = "KichBanVanHanhThuNghiem_KeHoachHopDong/update";
        public const string KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG_DELETE_LIST = "KichBanVanHanhThuNghiem_KeHoachHopDong/delete-list";

        // Báo cáo kiểm thử - Phạm vi kiểm thử
        public const string BAOCAOKIEMTHU_PHAMVIKIEMTHU_GETLIST = "BaoCaoKiemThu_PhamViKiemThu/get-list-paging";
        public const string BAOCAOKIEMTHU_PHAMVIKIEMTHU_INSERT = "BaoCaoKiemThu_PhamViKiemThu/insert";
        public const string BAOCAOKIEMTHU_PHAMVIKIEMTHU_UPDATE = "BaoCaoKiemThu_PhamViKiemThu/update";
        public const string BAOCAOKIEMTHU_PHAMVIKIEMTHU_DELETE_LIST = "BaoCaoKiemThu_PhamViKiemThu/delete-list";

        // Biên bản nghiệm thu - Thành phần tham gia
        public const string BIENBANNGHIEMTHU_THANHPHANTHAMGIA_GETLIST = "BienBanNghiemThu_ThanhPhanThamGia/get-list-paging";
        public const string BIENBANNGHIEMTHU_THANHPHANTHAMGIA_INSERT = "BienBanNghiemThu_ThanhPhanThamGia/insert";
        public const string BIENBANNGHIEMTHU_THANHPHANTHAMGIA_UPDATE = "BienBanNghiemThu_ThanhPhanThamGia/update";
        public const string BIENBANNGHIEMTHU_THANHPHANTHAMGIA_DELETE_LIST = "BienBanNghiemThu_ThanhPhanThamGia/delete-list";

        // Tiến độ dự án
        public const string TIENDODUAN_GETLIST = "tiendoduan/get-list";

        // CÂY DỰ ÁN
        public const string CAYDUAN_GETLISTDUAN = "cayduan/get-list-du-an";

        // CÂY HỒ SƠ DỰ ÁN
        public const string CAYHOSODUAN_GETLISTDUAN = "cayhosoduan/get-list-du-an";
        public const string CAYHOSODUAN_GETLISTLOAIHOSOBYDUANID = "cayhosoduan/get-list-loai-ho-so-by-du-an-id";
        public const string CAYHOSODUAN_GETLISTTAILIEU = "cayhosoduan/get-list-tai-lieu";
        public const string CAYHOSODUAN_GETTATCATEP = "cayhosoduan/get-tat-ca-tep";

        // CÂY HỒ SƠ DỰ ÁN - CHI PHÍ
        public const string CAYHOSODUAN_CHIPHI_GETLISTCHIPHI = "cayduan_chiphi/get-list";
        public const string CAYHOSODUAN_CHIPHI_GETBYID = "cayduan_chiphi/get-by-id";
        public const string CAYHOSODUAN_CHIPHI_GETBYPOST = "cayduan_chiphi/get-by-post";
        public const string CAYHOSODUAN_CHIPHI_INSERT = "cayduan_chiphi/insert";
        public const string CAYHOSODUAN_CHIPHI_UPDATE = "cayduan_chiphi/update";
        public const string CAYHOSODUAN_CHIPHI_DELETE_LIST = "cayduan_chiphi/delete-list";

        #endregion
        // Biên bản nghiệm thu cài đặt - Thành phần tham gia
        public const string BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_GETLIST = "BienBanNghiemThuCaiDat_ThanhPhanThamGia/get-list-paging";
        public const string BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_INSERT = "BienBanNghiemThuCaiDat_ThanhPhanThamGia/insert";
        public const string BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_UPDATE = "BienBanNghiemThuCaiDat_ThanhPhanThamGia/update";
        public const string BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_DELETE_LIST = "BienBanNghiemThuCaiDat_ThanhPhanThamGia/delete-list";

        // Biên bản xác nhận HDSD - Thành phần tham gia
        public const string BIENBANXACNHANHDSD_THANHPHANTHAMGIA_GETLIST = "BienBanXacNhanHDSD_ThanhPhanThamGia/get-list-paging";
        public const string BIENBANXACNHANHDSD_THANHPHANTHAMGIA_INSERT = "BienBanXacNhanHDSD_ThanhPhanThamGia/insert";
        public const string BIENBANXACNHANHDSD_THANHPHANTHAMGIA_UPDATE = "BienBanXacNhanHDSD_ThanhPhanThamGia/update";
        public const string BIENBANXACNHANHDSD_THANHPHANTHAMGIA_DELETE_LIST = "BienBanXacNhanHDSD_ThanhPhanThamGia/delete-list";

        // Biên bản bàn giao mã nguồn - Thành phần tham gia
        public const string BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA_GETLIST = "BienBanBanGiaoMaNguon_ThanhPhanThamGia/get-list-paging";
        public const string BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA_INSERT = "BienBanBanGiaoMaNguon_ThanhPhanThamGia/insert";
        public const string BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA_UPDATE = "BienBanBanGiaoMaNguon_ThanhPhanThamGia/update";
        public const string BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA_DELETE_LIST = "BienBanBanGiaoMaNguon_ThanhPhanThamGia/delete-list";

        // Quản lý dự án - Thành phần tham gia
        public const string QUANLYDUAN_THANHPHANTHAMGIA_GETLIST = "QuanLyDuAn_ThanhPhanThamGia/get-list-paging";
        public const string QUANLYDUAN_THANHPHANTHAMGIA_INSERT = "QuanLyDuAn_ThanhPhanThamGia/insert";
        public const string QUANLYDUAN_THANHPHANTHAMGIA_UPDATE = "QuanLyDuAn_ThanhPhanThamGia/update";
        public const string QUANLYDUAN_THANHPHANTHAMGIA_DELETE_LIST = "QuanLyDuAn_ThanhPhanThamGia/delete-list";
        public const string QUANLYDUAN_THANHPHANTHAMGIA_GET_DAI_DIEN_DON_VI_FOR_COMBOBOX = "QuanLyDuAn_ThanhPhanThamGia/get-all-dai-dien-don-vi-for-combobox";

        #region NGHIEPVU

        //HOSOMAU
        public const string HOSOMAU_GETLIST = "hosomau/get-list";
        public const string HOSOMAU_GETBYID = "hosomau/get-by-id";
        public const string HOSOMAU_GETBYPOST = "hosomau/get-by-post";
        public const string HOSOMAU_INSERT = "hosomau/insert";
        public const string HOSOMAU_UPDATE = "hosomau/update";
        public const string HOSOMAU_DELETE = "hosomau/delete";
        public const string HOSOMAU_DELETELIST = "hosomau/delete-list";
        public const string HOSOMAU_BIEUMAU_GETLIST = "hosomau/bieumau/get-list";
        public const string HOSOMAU_BIEUMAU_INSERT = "hosomau/bieumau/insert";
        public const string HOSOMAU_BIEUMAU_UPDATE = "hosomau/bieumau/update";
        public const string HOSOMAU_BIEUMAU_DELETELIST = "hosomau/bieumau/delete-list";

        // XỬ LÝ CÔNG VIỆC
        public const string XULYCONGVIEC_GETLISTTAMUNG = "xulycongviec/get-list-tam-ung";
        public const string XULYCONGVIEC_GETLISTTHANHTOANTAMUNG = "xulycongviec/get-list-thanh-toan-tam-ung";
        public const string XULYCONGVIEC_GETLISTDENGHITHANHTOANTAMUNG = "xulycongviec/get-list-de-nghi-thanh-toan-tam-ung";

        #endregion

        #region TAICHINH
        //QUANLYCHI
        public const string QUANLYCHI_GETALLFORCOMBOBOX = "quanlychi/get-all-combobox";
        public const string QUANLYCHI_GETLIST = "quanlychi/get-list";
        public const string QUANLYCHI_GETBYID = "quanlychi/get-by-id";
        public const string QUANLYCHI_GETBYPOST = "quanlychi/get-by-post";
        public const string QUANLYCHI_INSERT = "quanlychi/insert";
        public const string QUANLYCHI_UPDATE = "quanlychi/update";
        public const string QUANLYCHI_DELETE = "quanlychi/delete";
        public const string QUANLYCHI_DELETELIST = "quanlychi/delete-list";
        public const string QUANLYCHI_DUYET = "quanlychi/duyet";
        public const string QUANLYCHI_GUITHONGTIN = "quanlychi/guithongtin";
        public const string QUANLYCHICHITIET_GETLIST = "quanlychi/get-list-chi-tiet";
        public const string QUANLYCHICHITIET_INSERT = "quanlychi/insert-chi-tiet";
        public const string QUANLYCHICHITIET_UPDATE = "quanlychi/update-chi-tiet";
        public const string QUANLYCHICHITIET_DELETELIST = "quanlychi/delete-list-chi-tiet";
        public const string QUANLYCHI_GETALLCOMBOBOX_NGUONCHI = "quanlychi/get-all-combobox-nguon-chi";

        //QUANLYTHU
        public const string QUANLYTHU_GETLIST = "quanlythu/get-list";
        public const string QUANLYTHU_GETBYID = "quanlythu/get-by-id";
        public const string QUANLYTHU_GETBYPOST = "quanlythu/get-by-post";
        public const string QUANLYTHU_GETTHONGKEDUAN = "quanlythu/get-thong-ke-thu-du-an";
        public const string QUANLYTHU_INSERT = "quanlythu/insert";
        public const string QUANLYTHU_UPDATE = "quanlythu/update";
        public const string QUANLYTHU_DELETE = "quanlythu/delete";
        public const string QUANLYTHU_DELETELIST = "quanlythu/delete-list";
        public const string QUANLYTHU_DUYET = "quanlythu/duyet";
        public const string QUANLYTHU_BODUYET = "quanlythu/bo-duyet";
        public const string QUANLYTHU_GUIDUYET = "quanlythu/gui-duyet";
        public const string QUANLYTHU_TIMHOPDONG = "quanlythu/tim-hop-dong";
        public const string QUANLYTHU_SODU = "quanlythu/so-du-tai-khoan";
        public const string QUANLYTHU_GUITHONGTIN = "quanlythu/guithongtin";
        public const string QUANLYTHUCHITIET_GETLIST = "quanlythu/get-list-chi-tiet";
        public const string QUANLYTHUCHITIET_INSERT = "quanlythu/insert-chi-tiet";
        public const string QUANLYTHUCHITIET_UPDATE = "quanlythu/update-chi-tiet";
        public const string QUANLYTHUCHITIET_DELETELIST = "quanlythu/delete-list-chi-tiet";

        //=== QUY TRÌNH XỬ LÝ PHIẾU TÀI CHÍNH ===//
        public const string QUYTRINHXULYPHIEUTAICHINH_GETLIST = "QuyTrinhXuLyPhieuTaiChinh/get-list";
        public const string QUYTRINHXULYPHIEUTAICHINH_GETBYID = "QuyTrinhXuLyPhieuTaiChinh/get-by-id";
        public const string QUYTRINHXULYPHIEUTAICHINH_GETBYPOST = "QuyTrinhXuLyPhieuTaiChinh/get-by-post";
        public const string QUYTRINHXULYPHIEUTAICHINH_INSERT = "QuyTrinhXuLyPhieuTaiChinh/insert";
        public const string QUYTRINHXULYPHIEUTAICHINH_UPDATE = "QuyTrinhXuLyPhieuTaiChinh/update";
        public const string QUYTRINHXULYPHIEUTAICHINH_DELETELIST = "QuyTrinhXuLyPhieuTaiChinh/delete-list";
        public const string QUYTRINHXULYPHIEUTAICHINH_GETALLFORCOMBOBOX_LOAIPHIEUTAICHINH = "QuyTrinhXuLyPhieuTaiChinh/get-all-combobox-loai-phieu-tai-chinh";
        public const string QUYTRINHXULYPHIEUTAICHINH_GETALLFORCOMBOBOX_VAITRO = "QuyTrinhXuLyPhieuTaiChinh/get-all-combobox-vai-tro";

        //=== QUY TRÌNH XỬ LÝ PHIẾU TÀI CHÍNH - THÀNH PHẦN THAM GIA ===//
        public const string QTXLPTC_THANHPHANTHAMGIA_GETLIST = "QTXLPTC_ThanhPhanThamGia/get-list";
        public const string QTXLPTC_THANHPHANTHAMGIA_INSERT = "QTXLPTC_ThanhPhanThamGia/insert";
        public const string QTXLPTC_THANHPHANTHAMGIA_UPDATE = "QTXLPTC_ThanhPhanThamGia/update";
        public const string QTXLPTC_THANHPHANTHAMGIA_DELETELIST = "QTXLPTC_ThanhPhanThamGia/delete-list";

        #endregion
        #region LIÊN THÔNG MÁY CHẤM CÔNG
        public const string LIENTHONG_MAYCHAMCONG_GETLISTCONGVIEC = "LienThongMayChamCong/get-list-congviec";
        public const string LIENTHONG_MAYCHAMCONG_XACNHANCONGVIECFORALL = "LienThongMayChamCong/xacnhancongviec-for-all";
        #endregion
        #region CA LÀM VIỆC
        public const string CALAMVIEC_GETALLFORCOMBOBOX = "calamviec/get-all-combobox";
        public const string CALAMVIEC_DANHSACH = "calamviec/danh-sach";
        public const string CALAMVIEC_THEM = "calamviec/them";
        public const string CALAMVIEC_SUA = "calamviec/sua";
        public const string CALAMVIEC_XOA = "calamviec/xoa";
        #endregion
        #region CHẤM CÔNG HIỆN TRƯỜNG
        public const string QUANLYCHAMCONGCHAMCONG_GETLIST = "CHAMCONG/get-list-paging-quanlychamcong";
        public const string QUANLYCHAMCONGCHAMCONG_GETLIST_LICHSU = "CHAMCONG/get-list-paging-quanlychamcong-lichsu";
        #endregion
        #region DỮ LIỆU CHẤM CÔNG (CHO NHÂN VIÊN SỬ DỤNG)
        public const string DULIEUCHAMCONG_GETLIST = "DuLieuChamCong/get-list-paging";
        public const string DULIEUCHAMCONG_GETLIST_LICHSU = "DuLieuChamCong/get-list-paging-lichsu";
        public const string CHAMCONGCHINHLY_IMPORT = "ChamCongNhanVien/import";
        public const string CHAMCONGCHINHLY_GETLIST = "ChamCongNhanVien/get-list-paging";
        public const string CHAMCONGCHINHLY_DELETELIST = "ChamCongNhanVien/delete-list";
        public const string CHAMCONGCHINHLY_DOWNLOAD_TEMPLATE = "ChamCongNhanVien/download-template";
        #endregion
        //CHAMCONG
        #region CHẤM CÔNG
        public const string CHAMCONG_GETLIST = "CHAMCONG/get-list-paging";
        public const string CHAMCONGTAIKHOAN_GETLIST = "CHAMCONG/get-list-paging-cham-cong-tai-khoan";
        public const string CHAMCONG_GETBYID = "CHAMCONG/get-by-id";
        public const string CHAMCONG_GETBYPOST = "CHAMCONG/get-by-post";
        public const string CHAMCONG_INSERT = "CHAMCONG/insert";
        public const string CHAMCONG_UPDATE = "CHAMCONG/update";
        public const string CHAMCONG_DELETELIST = "CHAMCONG/delete-list";
        public const string CHAMCONG_CHAMCONGTAIHIENTRUONG = "CHAMCONG/chamcongtaihientruong";
        public const string CHAMCONG_CHAMCONGTAIHIENTRUONG_GETBYID = "CHAMCONG/chamcongtaihientruong-get-by-id";
        public const string CHAMCONG_THONGKEKETQUACHAMCONGCANHANTHEOTHANG = "CHAMCONG/thongkeketquachamcongcanhan-theothang";
        #endregion
        #region THONGKE
        //THỐNG KÊ LỢI NHUẬN BÁN HÀNG
        public const string THONGKELOINHUANBANHANG_GETLISTEXPORT = "thongkeloinhuanbanhang/export";

        // BẢNG XUẤT NHẬP TỒN KHO
        public const string XUATNHAPTONKHO_GETLISTEXPORT = "XuatNhapTonKho/export";

        //QUANLICONGVIEC
        public const string QUANLICONGVIEC_GETLISTEXPORT = "thongke/export-excel-bao-cao-cong-viec";
        public const string THONGKEBAOCAOCONGVIECCANHAN = "thongkebaocaocongvieccanhan/bao-cao-cong-viec-tung-ca-nhan-theo-thang";
        public const string THONGKEXULY = "thongkebaocaocongvieccanhan/thong-ke-xu-ly";
        public const string THONGKEBAOCAOCONGVIECCANHANNEW = "thongkebaocaocongvieccanhan/bao-cao-cong-viec-tung-ca-nhan-theo-thang-new";
        public const string THONGKEBAOCAOCONGVIECCAPDUOI = "thongkebaocaocongvieccanhan/bao-cao-cong-viec-cap-duoi";
        public const string THONGKEBAOCAOCONGVIECCANHAN_EXPORTPHIEULUONG = "thongkebaocaocongvieccanhan/export-phieu-luong-ca-nhan";
        public const string THONGKEBAOCAOCONGVIECCANHAN_GETPHIEULUONG = "thongkebaocaocongvieccanhan/get-phieu-luong-ca-nhan";
        public const string THONGKESOGIOCONG_DULIEU = "thongkesogiocong/du-lieu";
        public const string THONGKESOGIOCONGNHANVIEN = "thongkesogiocong/export-excel-thong-ke-so-gio-cong-nhan-vien";
        public const string THONGKESOGIOCONGPHONGBAN = "thongkesogiocong/thongke-giocongthang";
        public const string THONGKESOGIOCONGLOAITRU = "thongkesogiocong/thongke-loaitru";   // 11/12/2026 tối — loại trừ Kết quả tích luỹ (chỉ ceo)
        public const string THONGKESOGIOCONGHEADERCANHAN = "thongkesogiocong/thongke-header-canhan";

        //QUANLISOGIOCONGTHEODUAN
        public const string THONGKESOGIOCONGTHEODUAN = "ThongKeSoGioCongTheoDuAn/export-excel-thong-ke-so-gio-cong-theo-duan";
        public const string THEODOI_GIOCONG_HOPDONG = "ThongKeSoGioCongTheoDuAn/theo-doi-hop-dong";
        public const string THEODOI_GIOCONG_HOPDONG_VIEC = "ThongKeSoGioCongTheoDuAn/theo-doi-hop-dong-viec";
        public const string THONGKECONGVIECOT_GETLIST = "ThongKeCongViecOT/get-list";
        public const string THONGKECONGVIECOT_EXPORT = "ThongKeCongViecOT/export";

        //QUANLISOGIOCONGTHEODUAN

        // HOME
        public const string HOME_GET_KPI = "home/get-kpi";
        public const string HOME_GET_LICH_CONG_TAC = "home/get-lich-cong-tac";
        public const string HOME_GET_CHI_TIET_NHAN_SU = "home/get-chi-tiet-nhan-su";
        public const string HOME_GET_THONG_BAO = "home/get-thong-bao";
        public const string HOME_GET_BUG_CHART = "home/get-bug-chart";
        public const string HOME_GET_LIST_TRANG_THAI_NHAN_VIEN = "home/get-list-trang-thai-nhan-vien";
        public const string HOME_GET_LIST_SO_GIO_CONG_NHAN_VIEN_TUY_CHINH = "home/get-list-so-gio-cong-nhan-vien-tuy-chinh";

        public const string HOME_GetKpiTongQuanAsync = "home/get-kpi-tong-quan-async";
        public const string HOME_GetThuChiTheoThangAsync = "home/get-thu-chi-theo-thang-async";
        public const string HOME_GetCoCauChiPhiAsync = "home/get-co-cau-chi-phi-async";
        public const string HOME_GetPhuongThucThanhToanAsync = "home/get-phuong-thuc-thanh-toan-async";
        public const string HOME_GetPortfolioDuAnAsync = "home/get-portfolio-du-an-async";
        public const string HOME_GetPhieuChoDuyetAsync = "home/get-phieu-cho-duyet-async";
        public const string HOME_GetNhanSuTaiChinhAsync = "home/get-nhan-su-tai-chinh-async";
        public const string HOME_GetCanhBaoAsync = "home/get-canh-bao-async";
        public const string HOME_GetDuAnLookupAsync = "home/get-du-an-look-up-async";
        public const string HOME_GetGiaiDoanLookupAsync = "home/get-giai-doan-look-up-async";
        public const string HOME_GetTaiKhoanLookupAsync = "home/get-tai-khoan-look-up-async";




        // THỐNG KÊ QUẢN LÝ CHI
        public const string THONGKEQUANLYCHI_EXPORT = "ThongKeQuanLyChi/export";

        // THỐNG KÊ VIỆC
        public const string THONGKEVIEC_SOGIOCONGNHANVIENSOVOICONGTY = "ThongKeViec/thong-ke-so-gio-cong-nhan-vien-so-voi-cong-ty";
        public const string THONGKEVIEC_THONGKESOGIOOTCANHAN = "ThongKeViec/thong-ke-so-gio-ot-ca-nhan";
        public const string THONGKEVIEC_SOGIOCONGPHONGBANSOVOICONGTY = "ThongKeViec/thong-ke-so-gio-cong-phong-ban-so-voi-cong-ty";
        public const string THONGKEVIEC_SOGIOCONGDUANSOVOICONGTY = "ThongKeViec/thong-ke-so-gio-cong-du-an-so-voi-cong-ty";
        public const string THONGKEVIEC_SODUANQUAHANSOVOICONGTY = "ThongKeViec/thong-ke-so-du-an-qua-han-so-voi-cong-ty";
        public const string THONGKEVIEC_SOGIOCONGQUAHANSOVOICONGTY = "ThongKeViec/thong-ke-so-gio-cong-qua-han-so-voi-cong-ty";
        public const string THONGKEVIEC_SOGIOCONGQUAHANSOVOIPHONGBAN = "ThongKeViec/thong-ke-so-gio-cong-qua-han-so-voi-phong-ban";
        public const string THONGKEVIEC_CANHANQUAHAN2THANGLIENTIEP = "ThongKeViec/thong-ke-ca-nhan-qua-han-2-thang-lien-tiep";
        public const string THONGKEVIEC_NHANVIENCOSOGIOVUOTMUCCHUAN = "ThongKeViec/thong-ke-nhan-vien-co-so-gio-vuot-muc-chuan";

        // THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN THEO DỰ ÁN
        public const string SOGIOCONGNHANVIENSOVOIDUAN_DULIEU = "SoGioCongNhanVienSoVoiDuAn/du-lieu";
        public const string THONGKE_SOGIOCONGNHANVIENTHEODUAN_EXPORT = "SoGioCongNhanVienSoVoiDuAn/export-excel";
        #endregion

        #region THÔNG TIN NHÂN SỰ
        public const string THONGTINNHANSU_GETALLFORCOMBOBOX = "ThongTinNhanSu/get-all-combobox";
        public const string THONGTINNHANSU_GETLIST = "ThongTinNhanSu/get-list";
        public const string THONGTINNHANSU_GETBYID = "ThongTinNhanSu/get-by-id";
        public const string THONGTINNHANSU_GETBYPOST = "ThongTinNhanSu/get-by-post";
        public const string THONGTINNHANSU_INSERT = "ThongTinNhanSu/insert";
        public const string THONGTINNHANSU_UPDATE = "ThongTinNhanSu/update";
        public const string THONGTINNHANSU_UPDATE_PROFILE = "ThongTinNhanSu/update-profile";
        public const string THONGTINNHANSU_DELETE = "ThongTinNhanSu/delete";
        public const string THONGTINNHANSU_DELETELIST = "ThongTinNhanSu/delete-list";
        public const string THONGTINNHANSU_GETALLBYPHONGBAN = "ThongTinNhanSu/get-all-by-phong-ban-id";
        public const string THONGTINNHANSU_TAONHANHTAIKHOAN = "ThongTinNhanSu/tao-nhanh-tai-khoan";
        public const string THONGTINNHANSU_DOWNLOAD_TEMPLATE = "ThongTinNhanSu/download-template";
        public const string THONGTINNHANSU_UPLOAD_DATA = "ThongTinNhanSu/upload-data";
        public const string THONGTINNHANSU_GETDATA_NHANUOC_COMBOBOX = "ThongTinNhanSu/get-data-nha-nuoc-for-combobox";
        public const string THONGTINNHANSU_GETDATA_TRINHDO_COMBOBOX = "ThongTinNhanSu/get-data-trinh-do-for-combobox";
        public const string THONGTINNHANSU_GETDATA_CHUCDANH_COMBOBOX = "ThongTinNhanSu/get-data-chuc-danh-for-combobox";
        public const string THONGTINNHANSU_GETDATA_TINHTRANG_HONNHAN_COMBOBOX = "ThongTinNhanSu/get-data-tinh-trang-hon-nhan-for-combobox";


        public const string THONGTINNHANSU_CALCULATE = "ThongTinNhanSu/calculate";
        public const string THONGTINNHANSU_CALCULATEALLL = "ThongTinNhanSu/calculateall";

        public const string THONGTINNHANSU_GETLISTPAYROLL = "ThongTinNhanSu/get-list-payroll";
        public const string THONGTINNHANSU_LUONG_DIEUCHINH_SAVE = "ThongTinNhanSu/luong-dieuchinh-save";
        public const string THONGTINNHANSU_LUONG_DIEUCHINH_RESTORE = "ThongTinNhanSu/luong-dieuchinh-restore";
        public const string CANHBAO_THEODOI = "quanlychi/canh-bao-theo-doi";
        public const string QUANLYCHI_BAOCAOLOINHUAN = "quanlychi/bao-cao-loi-nhuan";
        public const string QUANLYCHI_NGANSACHDUAN = "quanlychi/ngan-sach-du-an";
        public const string QUANLYCHI_BAOCAOTHONGMINH = "quanlychi/bao-cao-thong-minh";
        public const string QUANLYCHI_SUCKHOE = "quanlychi/suc-khoe";
        public const string QUANLYCHI_PHUONGAN = "quanlychi/phuong-an";
        public const string QUANLYCHI_SOTHEODOI = "quanlychi/so-theo-doi";
        public const string QUANLYCHI_SOKETOAN = "quanlychi/so-ke-toan";
        public const string QUANLYCHI_KHACHHANG = "quanlychi/khach-hang";
        public const string THONGTINNHANSU_CHILUONG_GETLIST = "ThongTinNhanSu/payroll-chi-luong-list";
        public const string THONGTINNHANSU_CHILUONG = "ThongTinNhanSu/payroll-chi-luong";
        public const string THONGTINNHANSU_TONGQUAN = "ThongTinNhanSu/tong-quan";
        public const string THONGTINNHANSU_DANHGIA = "ThongTinNhanSu/payroll-danh-gia";
        public const string THONGTINNHANSU_KETOANLUONG = "ThongTinNhanSu/payroll-ke-toan";
        public const string THONGTINNHANSU_LAPPHIEULUONG = "ThongTinNhanSu/payroll-lap-phieu";
        public const string THONGTINNHANSU_VINHDANH = "ThongTinNhanSu/payroll-vinh-danh";
        public const string THONGTINNHANSU_PAYROLLAPPROVE = "ThongTinNhanSu/payroll-approve";
        public const string THONGTINNHANSU_GETPAYROLLMONTHMODELBYID = "ThongTinNhanSu/get-payroll-month-model-by-Id";

        public const string THONGTINNHANSU_PAYROLL_GETLISTCONFIG = "ThongTinNhanSu/payroll-get-list-config";
        public const string THONGTINNHANSU_PAYROLL_GETCONFIGBYID = "ThongTinNhanSu/payroll-get-config-by-id";
        public const string THONGTINNHANSU_PAYROLL_SAVECONFIG = "ThongTinNhanSu/payroll-save-config";
        public const string THONGTINNHANSU_PAYROLL_DELETECONFIG = "ThongTinNhanSu/payroll-delete-config";
        public const string THONGTINNHANSU_PAYROLL_GETFACTORS = "ThongTinNhanSu/payroll-get-factors";
        public const string THONGTINNHANSU_PAYROLL_SAVEFACTOR = "ThongTinNhanSu/payroll-save-factor";
        public const string THONGTINNHANSU_PAYROLL_DELETEFACTOR = "ThongTinNhanSu/payroll-delete-factor";

        public const string THONGTINNHANSU_PAYROLL_KHOITAO = "ThongTinNhanSu/payroll-khoitao";
        public const string THONGTINNHANSU_PAYROLL_NANGCAPDINHKY = "ThongTinNhanSu/payroll-nang-cap-dinh-ky";
        public const string THONGTINNHANSU_PAYROLL_CAPNHAT = "ThongTinNhanSu/payroll-cap-nhat";
        public const string THONGTINNHANSU_PAYROLL_NANGCAPDINHKYALL = "ThongTinNhanSu/payroll-nang-cap-all";



        public const string THONGTINNHANSU_BACLUONG_DELETE = "ThongTinNhanSu/bacluong-delete";
        public const string THONGTINNHANSU_BACLUONG_SAVE = "ThongTinNhanSu/bacluong-save";
        public const string THONGTINNHANSU_BACLUONG_GETBYID = "ThongTinNhanSu/bacluong-get-by-id";
        public const string THONGTINNHANSU_BACLUONG_GETLIST = "ThongTinNhanSu/bacluong-get-list";
        public const string THONGTINNHANSU_BACLUONG_GETBYCHUCVU = "ThongTinNhanSu/bacluong-get-by-chucvu";


        public const string THONGTINNHANSU_NGACHLUONG_DELETE = "ThongTinNhanSu/ngachluong-delete";
        public const string THONGTINNHANSU_NGACHLUONG_SAVE = "ThongTinNhanSu/ngachluong-save";
        public const string THONGTINNHANSU_NGACHLUONG_GETBYID = "ThongTinNhanSu/ngachluong-get-by-id";
        public const string THONGTINNHANSU_NGACHLUONG_GETLIST = "ThongTinNhanSu/ngachluong-get-list";
        public const string THONGTINNHANSU_NGACHLUONG_COMBOBOX = "ThongTinNhanSu/ngachluong-combobox";
        public const string THONGTINNHANSU_NGACHLUONG_NGACHCHUCVU = "ThongTinNhanSu/ngachluong-ngach-chuc-vu";


        public const string THONGTINNHANSU_ALLOWANCE_GETLIST = "ThongTinNhanSu/allowance-get-list";
        public const string THONGTINNHANSU_ALLOWANCE_GETBYID = "ThongTinNhanSu/allowance-get-by-id";
        public const string THONGTINNHANSU_ALLOWANCE_GETBYPOST = "ThongTinNhanSu/allowance-get-by-post";
        public const string THONGTINNHANSU_ALLOWANCE_SAVE = "ThongTinNhanSu/allowance-save";
        public const string THONGTINNHANSU_ALLOWANCE_DELETE = "ThongTinNhanSu/allowance-delete";
        public const string THONGTINNHANSU_ALLOWANCE_DELETELIST = "ThongTinNhanSu/allowance-delete-list";
        public const string THONGTINNHANSU_ALLOWANCE_GETRATES = "ThongTinNhanSu/allowance-get-rates";
        public const string THONGTINNHANSU_ALLOWANCE_SAVERATE = "ThongTinNhanSu/allowance-save-rate";
        public const string THONGTINNHANSU_ALLOWANCE_DELETERATE = "ThongTinNhanSu/allowance-delete-rate";
        public const string THONGTINNHANSU_ALLOWANCE_GETCOMBOBOX = "ThongTinNhanSu/allowance-get-combobox";

        public const string THONGTINNHANSU_COM_GETLIST = "ThongTinNhanSu/com-get-list";
        public const string THONGTINNHANSU_COM_GETBYID = "ThongTinNhanSu/com-get-by-id";
        public const string THONGTINNHANSU_COM_SAVE = "ThongTinNhanSu/com-save";
        public const string THONGTINNHANSU_COM_DELETE = "ThongTinNhanSu/com-delete";


        public const string THONGTINNHANSU_DOCHAI_GETLIST = "ThongTinNhanSu/dochai-get-list";
        public const string THONGTINNHANSU_DOCHAI_GETBYID = "ThongTinNhanSu/dochai-get-by-id";
        public const string THONGTINNHANSU_DOCHAI_SAVE = "ThongTinNhanSu/dochai-save";
        public const string THONGTINNHANSU_DOCHAI_DELETE = "ThongTinNhanSu/dochai-delete";
        public const string THONGTINNHANSU_DOCHAI_GETPHUCAP = "ThongTinNhanSu/dochai-getphucap";

        public const string THONGTINNHANSU_BAOHIEM_GETLIST = "ThongTinNhanSu/baohiem-get-list";
        public const string THONGTINNHANSU_BAOHIEM_GETBYID = "ThongTinNhanSu/baohiem-get-by-id";
        public const string THONGTINNHANSU_BAOHIEM_SAVE = "ThongTinNhanSu/baohiem-save";
        public const string THONGTINNHANSU_BAOHIEM_DELETE = "ThongTinNhanSu/baohiem-delete";

        public const string THONGTINNHANSU_QUATRINHLUONG_GETBYNHANSUID = "ThongTinNhanSu/quatrinhluong-get-by-nhansuid";
        public const string THONGTINNHANSU_QUATRINHLUONG_GETDEFAULT = "ThongTinNhanSu/quatrinhluong-get-default";
        public const string THONGTINNHANSU_QUATRINHLUONG_GETQTLBYID = "ThongTinNhanSu/quatrinhluong-get-qtl-by-id";

        public const string THONGTINNHANSU_QUATRINHLUONG_GETLIST = "ThongTinNhanSu/quatrinhluong-get-list";
        public const string THONGTINNHANSU_QUATRINHLUONG_GETBYID = "ThongTinNhanSu/quatrinhluong-get-by-id";
        public const string THONGTINNHANSU_QUATRINHLUONG_SAVE = "ThongTinNhanSu/quatrinhluong-save";
        public const string THONGTINNHANSU_QUATRINHLUONG_DELETE = "ThongTinNhanSu/quatrinhluong-delete";
        public const string THONGTINNHANSU_QUATRINHLUONG_TIMELINE = "ThongTinNhanSu/quatrinhluong-timeline";

        public const string THONGTINNHANSU_QUATRINHLUONG_SUMARY = "ThongTinNhanSu/quatrinhluong-sumary";
        public const string THONGTINNHANSU_QUATRINHLUONG_AI_SUGGESTION = "ThongTinNhanSu/quatrinhluong-ai-suggestion";
        public const string THONGTINNHANSU_QUATRINHLUONG_SALARY_GRADE = "ThongTinNhanSu/quatrinhluong-salary-grade";


        public const string THONGTINNHANSU_LUONGCOSO_GETLIST = "ThongTinNhanSu/luongcoso-get-list";
        public const string THONGTINNHANSU_LUONGCOSO_GETBYID = "ThongTinNhanSu/luongcoso-get-by-id";
        public const string THONGTINNHANSU_LUONGCOSO_SAVE = "ThongTinNhanSu/luongcoso-save";
        public const string THONGTINNHANSU_LUONGCOSO_DELETE = "ThongTinNhanSu/luongcoso-delete";


        public const string THONGTINNHANSU_NGAYLAMVIEC_GETLIST = "ThongTinNhanSu/ngaylamviec-get-list";
        public const string THONGTINNHANSU_NGAYLAMVIEC_GETDETAIL = "ThongTinNhanSu/ngaylamviec-get-detail";
        public const string THONGTINNHANSU_NGAYLAMVIEC_GETNGAYNGHILEBYID = "ThongTinNhanSu/ngaylamviec-get-ngay-nghi-le-by-id";
        public const string THONGTINNHANSU_NGAYLAMVIEC_GENERATETHANGCONG = "ThongTinNhanSu/ngaylamviec-generate-thang-cong";
        public const string THONGTINNHANSU_NGAYLAMVIEC_LOCKTHANGCONG = "ThongTinNhanSu/ngaylamviec-lock-thang-cong";
        public const string THONGTINNHANSU_NGAYLAMVIEC_CHINHSACH = "ThongTinNhanSu/ngaylamviec-chinh-sach";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NGAYNGHILE = "ThongTinNhanSu/ngaylamviec-ngay-nghi-le";
        public const string THONGTINNHANSU_NGAYLAMVIEC_SAVENGAYNGHILE = "ThongTinNhanSu/ngaylamviec-save-ngay-nghi-le";
        public const string THONGTINNHANSU_NGAYLAMVIEC_DELETENGAYNGHILE = "ThongTinNhanSu/ngaylamviec-delete-ngay-nghi-le";


        public const string THONGTINNHANSU_NGAYLAMVIEC_GETLISTNHANSUNGAYLAMVIEC = "ThongTinNhanSu/ngaylamviec-getlist-nhansu-ngaylamviec";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NHANSUBYID = "ThongTinNhanSu/ngaylamviec-nhansu-byid";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NHANSU = "ThongTinNhanSu/ngaylamviec-nhansu";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NHANSUUPDATE = "ThongTinNhanSu/ngaylamviec-nhansu-update";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NHANSUCHOT = "ThongTinNhanSu/ngaylamviec-nhansu-chot";
        public const string THONGTINNHANSU_NGAYLAMVIEC_NHANSUMOKHOA = "ThongTinNhanSu/ngaylamviec-nhansu-mokhoa";


        public const string THONGTINNHANSU_LUONGKHOAN_GETLIST = "ThongTinNhanSu/luongkhoan-get-list";
        public const string THONGTINNHANSU_LUONGKHOAN_TINHLUONG = "ThongTinNhanSu/luongkhoan-tinhluong";
        public const string THONGTINNHANSU_LUONGKHOAN_GETLIST_TANGTHEM = "ThongTinNhanSu/luongkhoan-get-list-tangthem";
        public const string THONGTINNHANSU_LUONGKHOAN_GETBYID = "ThongTinNhanSu/luongkhoan-get-by-id";
        public const string THONGTINNHANSU_LUONGKHOAN_TANGTHEM_SAVE = "ThongTinNhanSu/luongkhoan-tangthem-save";
        public const string THONGTINNHANSU_LUONGKHOAN_TANGTHEM_DELETE = "ThongTinNhanSu/luongkhoan-tangthem-delete";
        public const string THONGTINNHANSU_LUONGKHOAN_NHANSU = "ThongTinNhanSu/luongkhoan-nhansu";
        public const string THONGTINNHANSU_LUONGKHOAN_SAVE = "ThongTinNhanSu/luongkhoan-save";

        public const string THONGTINNHANSU_LUONG_TONGHOP = "ThongTinNhanSu/luong-tonghop";
        public const string THONGTINNHANSU_LUONG_BAOHIEM = "ThongTinNhanSu/luong-baohiem";


        public const string THONGTINNHANSU_TAMUNG_GETLIST = "ThongTinNhanSu/tamung-getlist";
        public const string THONGTINNHANSU_TAMUNG_GETID = "ThongTinNhanSu/tamung-getid";
        public const string THONGTINNHANSU_TAMUNG_GENERATE = "ThongTinNhanSu/tamung-generate";
        public const string THONGTINNHANSU_TAMUNG_SAVE = "ThongTinNhanSu/tamung-save";
        public const string THONGTINNHANSU_TAMUNG_DELETE = "ThongTinNhanSu/tamung-delete";



        public const string THONGTINNHANSU_CHAMCONG_GETLIST = "ThongTinNhanSu/chamcong-getlist";


        public const string THONGTINNHANSU_TANGCATHANG_GETLIST = "ThongTinNhanSu/tangcathang-getlist";
        public const string THONGTINNHANSU_TANGCATHANG_CACULATE = "ThongTinNhanSu/tangcathang-calculate";
        public const string THONGTINNHANSU_TANGCATHANG_APPROVE = "ThongTinNhanSu/tangcathang-approve";
        public const string THONGTINNHANSU_TANGCATHANG_DELETE = "ThongTinNhanSu/tangcathang-delete";


        public const string THONGTINNHANSU_LUONGCOBAN_GETLIST = "ThongTinNhanSu/luongcoban-getlist";
        public const string THONGTINNHANSU_LUONGCOBAN_UPDATE = "ThongTinNhanSu/luongcoban-update";


        public const string THONGTINNHANSU_CANHAN_DASHBOARD = "ThongTinNhanSu/canhan-dashboard";
        public const string THONGTINNHANSU_CANHAN_CHART = "ThongTinNhanSu/canhan-chart";


        public const string THONGTINNHANSU_THANGBANGLUONG_SHEET = "ThongTinNhanSu/thangbangluong-sheet";
        public const string THONGTINNHANSU_THANGBANGLUONG_SAVE = "ThongTinNhanSu/thangbangluong-save";
        public const string THONGTINNHANSU_THANGBANGLUONG_DELETE = "ThongTinNhanSu/thangbangluong-delete";
        public const string THONGTINNHANSU_THANGBANGLUONG_GETBYID = "ThongTinNhanSu/thangbangluong-getbyid";

        public const string THONGTINNHANSU_TANGLUONG_GETREPORT = "ThongTinNhanSu/tangluong-getreport";
        public const string THONGTINNHANSU_TANGLUONG_GETBYID = "ThongTinNhanSu/tangluong-getbyid";
        public const string THONGTINNHANSU_TANGLUONG_SAVE = "ThongTinNhanSu/tangluong-save";
        public const string THONGTINNHANSU_TANGLUONG_DELETE = "ThongTinNhanSu/tangluong-delete";
        public const string THONGTINNHANSU_TANGLUONG_INFO = "ThongTinNhanSu/tangluong-info";

        // PHIẾU IN LƯƠNG
        public const string PHIEUINLUONG_GETPHIEUINLUONG = "PhieuInLuong/get-phieu-in-luong";
        public const string PHIEUINLUONG_EXPORT = "PhieuInLuong/export";


        // NGHỈ PHÉP
        public const string NGHIPHEP_GETALLFORCOMBOBOX = "nghiphep/get-all-combobox";
        public const string NGHIPHEP_GETLIST = "nghiphep/get-list";
        public const string NGHIPHEP_GETBYID = "nghiphep/get-by-id";
        public const string NGHIPHEP_GETBYPOST = "nghiphep/get-by-post";
        public const string NGHIPHEP_INSERT = "nghiphep/insert";
        public const string NGHIPHEP_UPDATE = "nghiphep/update";
        public const string NGHIPHEP_DELETELIST = "nghiphep/delete-list";
        public const string NGHIPHEP_GETTHOIGIANNGHICONLAI = "nghiphep/get-thoi-gian-nghi-con-lai";
        public const string NGHIPHEP_GUIDUYET = "nghiphep/gui-duyet";
        public const string NGHIPHEP_UPDATETRANGTHAIDUYETFORLIST = "nghiphep/update-trang-thai-duyet-for-list";
        public const string NGHIPHEP_UPDATETRANGTHAIDUYETFORALL = "nghiphep/update-trang-thai-duyet-for-all";
        public const string NGHIPHEP_EXPORT_WORD = "nghiphep/export-word";

        // LÀM VIỆC TẠI NHÀ
        public const string LAMVIECTAINHA_GETALLFORCOMBOBOX = "lamviectainha/get-all-combobox";
        public const string LAMVIECTAINHA_GETLIST = "lamviectainha/get-list";
        public const string LAMVIECTAINHA_GETBYID = "lamviectainha/get-by-id";
        public const string LAMVIECTAINHA_GETBYPOST = "lamviectainha/get-by-post";
        public const string LAMVIECTAINHA_INSERT = "lamviectainha/insert";
        public const string LAMVIECTAINHA_UPDATE = "lamviectainha/update";
        public const string LAMVIECTAINHA_DELETELIST = "lamviectainha/delete-list";
        public const string LAMVIECTAINHA_GUIDUYET = "lamviectainha/gui-duyet";
        public const string LAMVIECTAINHA_UPDATETRANGTHAIDUYETFORLIST = "lamviectainha/update-trang-thai-duyet-for-list";
        public const string LAMVIECTAINHA_UPDATETRANGTHAIDUYETFORALL = "lamviectainha/update-trang-thai-duyet-for-all";
        public const string LAMVIECTAINHA_EXPORT_WORD = "lamviectainha/export-word";

        // Phụ cấp cơm trưa
        public const string NHANSU_PHUCAP_COMTRUA_GETLIST = "PCComTrua/get-list";
        public const string NHANSU_PHUCAP_COMTRUA_GETBYID = "PCComTrua/get-by-id";
        public const string NHANSU_PHUCAP_COMTRUA_GETBYPOST = "PCComTrua/get-by-post";
        public const string NHANSU_PHUCAP_COMTRUA_INSERT = "PCComTrua/insert";
        public const string NHANSU_PHUCAP_COMTRUA_UPDATE = "PCComTrua/update";
        public const string NHANSU_PHUCAP_COMTRUA_DELETELIST = "PCComTrua/delete-list";

        // Phụ cấp xăng xe
        public const string NHANSU_PHUCAP_XANGXE_GETLIST = "PCXangXe/get-list";
        public const string NHANSU_PHUCAP_XANGXE_GETBYID = "PCXangXe/get-by-id";
        public const string NHANSU_PHUCAP_XANGXE_GETBYPOST = "PCXangXe/get-by-post";
        public const string NHANSU_PHUCAP_XANGXE_INSERT = "PCXangXe/insert";
        public const string NHANSU_PHUCAP_XANGXE_UPDATE = "PCXangXe/update";
        public const string NHANSU_PHUCAP_XANGXE_DELETELIST = "PCXangXe/delete-list";

        // Phụ cấp khác
        public const string NHANSU_PHUCAP_KHAC_GETLIST = "PCKhac/get-list";
        public const string NHANSU_PHUCAP_KHAC_GETBYID = "PCKhac/get-by-id";
        public const string NHANSU_PHUCAP_KHAC_GETBYPOST = "PCKhac/get-by-post";
        public const string NHANSU_PHUCAP_KHAC_INSERT = "PCKhac/insert";
        public const string NHANSU_PHUCAP_KHAC_UPDATE = "PCKhac/update";
        public const string NHANSU_PHUCAP_KHAC_DELETELIST = "PCKhac/delete-list";
        #endregion

        #region QUYẾT ĐỊNH ĐÀO TẠO BỒI DƯỠNG
        public const string QUYETDINHDAOTAOBOIDUONG_GETLIST = "QuyetDinhDaoTaoBoiDuong/get-list";
        public const string QUYETDINHDAOTAOBOIDUONG_GETBYID = "QuyetDinhDaoTaoBoiDuong/get-by-id";
        public const string QUYETDINHDAOTAOBOIDUONG_GETBYPOST = "QuyetDinhDaoTaoBoiDuong/get-by-post";
        public const string QUYETDINHDAOTAOBOIDUONG_INSERT = "QuyetDinhDaoTaoBoiDuong/insert";
        public const string QUYETDINHDAOTAOBOIDUONG_UPDATE = "QuyetDinhDaoTaoBoiDuong/update";
        public const string QUYETDINHDAOTAOBOIDUONG_DELETELIST = "QuyetDinhDaoTaoBoiDuong/delete-list";
        public const string QUYETDINHDAOTAOBOIDUONG_GETLISTLOPDAOTAO = "QuyetDinhDaoTaoBoiDuong/get-list-lopdaotao";
        public const string QUYETDINHDAOTAOBOIDUONG_GETLISTNHANSU = "QuyetDinhDaoTaoBoiDuong/get-list-nhansu";
        #endregion

        #region THÔNG TIN TÀI SẢN
        public const string THONGTINTAISAN_GETALLFORCOMBOBOX = "ThongTinTaiSan/get-all-combobox";
        public const string THONGTINTAISAN_GETLIST = "ThongTinTaiSan/get-list";
        public const string THONGTINTAISAN_GIATRI = "ThongTinTaiSan/gia-tri";
        public const string THONGTINTAISAN_VONGDOI = "ThongTinTaiSan/vong-doi";
        public const string THONGTINTAISAN_VITRI = "ThongTinTaiSan/vi-tri";
        public const string THONGTINTAISAN_LICHSUVITRI = "ThongTinTaiSan/lich-su-vi-tri";
        public const string THONGTINTAISAN_LUUVITRI = "ThongTinTaiSan/luu-vi-tri";
        public const string THONGTINTAISAN_NHACVITRI = "ThongTinTaiSan/nhac-vi-tri";
        public const string TAISANDANGQUANLY_VITRI = "TaiSanDangQuanLy/vi-tri";
        public const string TAISANDANGQUANLY_LICHSUVITRI = "TaiSanDangQuanLy/lich-su-vi-tri";
        public const string TAISANDANGQUANLY_LUUVITRI = "TaiSanDangQuanLy/luu-vi-tri";
        public const string THONGTINTAISAN_GETBYID = "ThongTinTaiSan/get-by-id";
        public const string THONGTINTAISAN_GETBYPOST = "ThongTinTaiSan/get-by-post";
        public const string THONGTINTAISAN_INSERT = "ThongTinTaiSan/insert";
        public const string THONGTINTAISAN_UPDATE = "ThongTinTaiSan/update";
        public const string THONGTINTAISAN_DELETE = "ThongTinTaiSan/delete";
        public const string THONGTINTAISAN_DELETELIST = "ThongTinTaiSan/delete-list";
        public const string THONGTINTAISAN_UPDATEALLBARCODE = "ThongTinTaiSan/update-all-barcode";
        // CHUYỂN GIAO TÀI SẢN
        public const string THONGTINTAISAN_CHUYENGIAOTAISAN = "ThongTinTaiSan/chuyen-giao-tai-san";
        public const string THONGTINTAISAN_GETLISTCHUYENGIAO = "ThongTinTaiSan/get-list-chuyen-giao";
        public const string THONGTINTAISAN_UPDATECHUYENGIAO = "ThongTinTaiSan/update-chuyen-giao";
        // TÀI SẢN ĐANG QUẢN LÝ
        public const string TAISANDANGQUANLY_GETLIST = "TaiSanDangQuanLy/get-list";
        public const string TAISANDANGQUANLY_GETBYID = "TaiSanDangQuanLy/get-by-id";
        public const string TAISANDANGQUANLY_XACNHANTAISAN = "TaiSanDangQuanLy/xac-nhan-tai-san";
        public const string TAISANDANGQUANLY_CHUYENGIAOTAISAN = "TaiSanDangQuanLy/chuyen-giao-tai-san";
        public const string TAISANDANGQUANLY_GETALLFORCOMBOBOX = "TaiSanDangQuanLy/get-all-combobox";
        // TÀI SẢN CẦN XỬ LÝ
        public const string TAISANCANXULY_GETLIST = "TaiSanCanXuLy/get-list";
        public const string TAISANCANXULY_GETBYID = "TaiSanCanXuLy/get-by-id";
        public const string TAISANCANXULY_GETBYPOST = "TaiSanCanXuLy/get-by-post";
        public const string TAISANCANXULY_INSERT = "TaiSanCanXuLy/insert";
        public const string TAISANCANXULY_UPDATE = "TaiSanCanXuLy/update";
        public const string TAISANCANXULY_DELETELIST = "TaiSanCanXuLy/delete-list";
        public const string TAISANCANXULY_GETALLLOAIXULYFORCOMBOBOX = "TaiSanCanXuLy/get-all-loai-xu-ly-for-combobox";
        #endregion

        #region KẾ HOẠCH CHI PHÍ DỰ ÁN
        public const string DUAN_KEHOACH_CHIPHI_GETLIST = "KeHoachChiPhi/get-list";
        public const string DUAN_KEHOACH_CHIPHI_GETBYID = "KeHoachChiPhi/get-by-id";
        public const string DUAN_KEHOACH_CHIPHI_GETBYPOST = "KeHoachChiPhi/get-by-post";
        public const string DUAN_KEHOACH_CHIPHI_PHANCAP = "KeHoachChiPhi/phan-cap";   // 12/12/2026 — phân cấp chi phí theo dự án
        public const string DUAN_KEHOACH_CHIPHI_INSERT = "KeHoachChiPhi/insert";
        public const string DUAN_KEHOACH_CHIPHI_UPDATE = "KeHoachChiPhi/update";
        public const string DUAN_KEHOACH_CHIPHI_DELETELIST = "KeHoachChiPhi/delete-list";
        public const string DUAN_KEHOACH_CHIPHI_GETCOMBOBOX_DUAN_CHUACO_KEHOACH = "KeHoachChiPhi/get-combobox-du-an-chua-co-ke-hoach";
        public const string DUAN_KEHOACH_CHIPHI_GUIDUYET = "KeHoachChiPhi/gui-duyet";
        public const string DUAN_KEHOACH_CHIPHI_DUYET = "KeHoachChiPhi/duyet";
        public const string DUAN_KEHOACH_CHIPHI_DENGHI_DIEUCHINH = "KeHoachChiPhi/de-nghi-dieu-chinh";
        public const string DUAN_KEHOACH_CHIPHI_GETLIST_PHIENBAN = "KeHoachChiPhi/get-list-phien-ban";
        public const string DUAN_KEHOACH_CHIPHI_EXPORT = "KeHoachChiPhi/export";
        #endregion
        #region GHI NHẬN CHI PHÍ THỰC TẾ DỰ ÁN
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_GETLIST = "GhiNhanChiPhiThucTeDuAn/get-list";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_GETLIST = "GhiNhanChiPhiThucTeDuAn/ghi-nhan-chi-phi-thuc-te-du-an-chi-tiet-get-list";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_GETBYPOST = "GhiNhanChiPhiThucTeDuAn/get-by-post";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_GETBYID = "GhiNhanChiPhiThucTeDuAn/get-by-id";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_INSERTORUPDATE = "GhiNhanChiPhiThucTeDuAn/insertorupdate";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_DELETELIST = "GhiNhanChiPhiThucTeDuAn/delete-list";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_DELETELIST = "GhiNhanChiPhiThucTeDuAn/delete-list-chi-tiet";
        public const string UPLOADFILE_GETLIST = "UploadFile/GetListFileUpload";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_UPLOADFILE_REMOVE = "UploadFile/RemoveFileUpload";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_DONGKEHOACH_GETBYID = "GhiNhanChiPhiThucTeDuAn/get-dong-ke-hoach-by-id";
        public const string DUAN_GHINHANCHIPHITHUCTEDUAN_DONGKEHOACH_GETALLFORCOMBOBOX = "GhiNhanChiPhiThucTeDuAn/get-dong-ke-hoach-combobox";
        #endregion

        #region Kế toán Phase 2 (hệ thống tài khoản + bút toán + sổ cái)
        public const string KT_TAIKHOAN_LIST = "ketoan/taikhoan-list";
        public const string KT_BUTTOAN_LIST = "ketoan/buttoan-list";
        public const string KT_BUTTOAN_SAVE = "ketoan/buttoan-save";
        public const string KT_BUTTOAN_DELETE = "ketoan/buttoan-delete";
        public const string KT_SOCAI = "ketoan/socai";
        // Hóa đơn điện tử (Phase 3)
        public const string HD_LIST = "hoadon/list";
        public const string HD_SAVE = "hoadon/save";
        public const string HD_KHACHHANG = "hoadon/khach-hang";   // Phase 21: khách dùng chung + dự án cho ô chọn
        public const string HD_DELETE = "hoadon/delete";
        public const string HD_THUEKE = "hoadon/thue-ke";
        public const string HD_XUAT_TU_DOT = "hoadon/xuat-tu-dot";   // Xuất HĐ từ đợt thanh toán hợp đồng
        public const string TT_DULIEU = "thutruoc/du-lieu";          // phase 16: thu trước trọn gói / tạm ứng HĐ
        public const string TT_GAN_PHIEUTHU = "thutruoc/gan-phieu-thu";
        public const string TT_CANTRU = "thutruoc/can-tru";
        public const string TT_XOA = "thutruoc/xoa";
        public const string TT_TAIKHOAN_NHAN = "thutruoc/taikhoan-nhan";   // VietQR: tài khoản nhận tiền
        public const string DS_GOIY = "doisoat/goi-y";                    // phase 17: đối soát sao kê ngân hàng
        public const string DS_GHI = "doisoat/ghi";
        // phase 22: vị trí chọn nhanh + người duyệt hoàn thành công việc chính
        public const string QCV_VITRI_GOIY = "qcv-vitri-duyet/vitri-goiy";
        public const string QCV_XL_CHITIET = "qcv-vitri-duyet/xl-chitiet";   // 01/12/2026 Xử lý công việc
        public const string QCV_XL_CAPNHAT = "qcv-vitri-duyet/xl-capnhat";
        public const string QCV_XL_GHIGIO = "qcv-vitri-duyet/xl-ghigio";
        public const string QCV_TONGQUAN_CANHAN = "qcv-vitri-duyet/tongquan-canhan";   // 11/12/2026 tab «Của tôi» Dashboard công việc
        public const string QCV_TONGQUAN_CANHAN_DS = "qcv-vitri-duyet/tongquan-canhan-ds";   // 12/12/2026 khuya: danh sách nhân viên có lương + tài khoản (CEO / toàn quyền QLDA)
        public const string QCV_TONGQUAN_PHONG = "qcv-vitri-duyet/tongquan-phong";   // 11/12/2026 hình 1.1.4 Trưởng phòng
        public const string QCV_TONGQUAN_CONGTY = "qcv-vitri-duyet/tongquan-congty";
        public const string QCV_VAI_NGUOIDUNG = "qcv-vitri-duyet/vai-nguoidung";   // 11/12/2026 khuya: menu 2 lớp (mã NS + vai)   // 11/12/2026 hình 1.1.5 Ban Giám đốc
        public const string QCV_TONGQUAN_QLDA = "qcv-vitri-duyet/tongquan-qlda";
        public const string QLDA_TONGQUAN = "qcv-vitri-duyet/qlda-tongquan";
        public const string QLDA_DANHSACH = "qcv-vitri-duyet/qlda-danhsach";
        public const string QLDA_BAOCAOTK = "qcv-vitri-duyet/qlda-baocaotk";   // 11/12/2026 hình 26–29 Báo cáo & Thống kê
        public const string QLDA_THONGTINTHEM = "qcv-vitri-duyet/qlda-thongtinthem";   // 11/12/2026 hình 21   // 11/12/2026 hình 20   // 11/12/2026 hình 19 QLDA › 01. Tổng quan   // 11/12/2026 hình 1.1.3 QLDA
        public const string QCV_TONGQUAN_DUAN = "qcv-vitri-duyet/tongquan-duan";   // 11/12/2026 hình 1.1.2 Leader dự án
        public const string QCV_TONGQUAN_DONVI = "qcv-vitri-duyet/tongquan-donvi";   // 11/12/2026 tab «Việc đơn vị» Dashboard công việc
        public const string QCV_CHOTKY = "qcv-vitri-duyet/chotky";   // 11/12/2026 chốt việc định kỳ
        public const string QCV_KHOILUONG = "qcv-vitri-duyet/khoiluong";   // 11/12/2026 khối lượng + báo cáo nhanh
        public const string QCV_DONVIEC = "qcv-vitri-duyet/donviec";   // 14/12/2026 dọn việc tồn
        public const string QCV_CONLAI = "qcv-vitri-duyet/conlai";   // 13/12/2026 còn bao nhiêu việc + chép hôm qua
        public const string QCV_THUVIEN = "qcv-vitri-duyet/thuvien";   // 11/12/2026 Thư viện công việc chuẩn (sp_DUAN_CongViecMau)
        public const string QCV_XL_THEMCHITIET = "qcv-vitri-duyet/xl-themchitiet";   // 02/12/2026
        public const string QCV_XL_TRINHDUYET = "qcv-vitri-duyet/xl-trinhduyet";     // 02/12/2026
        public const string QCV_XL_DOITRANGTHAI = "qcv-vitri-duyet/xl-doitrangthai"; // 02/12/2026
        public const string QCV_VIECCON_DAXOA = "qcv-vitri-duyet/vieccon-daxoa";     // 15/12/2026
        public const string QCV_XL_XOACHITIET = "qcv-vitri-duyet/xl-xoachitiet";     // 02/12/2026
        public const string QCV_XL_KETQUA = "qcv-vitri-duyet/xl-ketqua";             // 02/12/2026
        public const string QCV_XL_DINHKEM = "qcv-vitri-duyet/xl-dinhkem";           // 02/12/2026
        public const string QCV_PV_DEMNHANH = "qcv-vitri-duyet/pv-dem-nhanh";
        public const string QCV_PV_DEMNHOM = "qcv-vitri-duyet/pv-dem-nhom";     // 03/12/2026 Phân việc: tổng từng nhóm (Nhóm theo)
        public const string QCV_UUTIEN = "qcv-vitri-duyet/uu-tien";
        public const string QCV_BANTIN_NHAN = "qcv-vitri-duyet/bantin-nhan";
        public const string QCV_BOLOC_DS = "qcv-vitri-duyet/boloc-ds";     // 03/12/2026 bộ lọc đã lưu dùng chung
        public const string QCV_BOLOC_LUU = "qcv-vitri-duyet/boloc-luu";
        public const string QCV_BOLOC_XOA = "qcv-vitri-duyet/boloc-xoa";   // 01/12/2026 bật / tắt bản tin việc 8h   // 01/12/2026 mức ưu tiên công việc   // 01/12/2026 Phân việc: số ô lọc nhanh
        public const string QCV_VITRI_LUU = "qcv-vitri-duyet/vitri-luu";
        public const string QCV_VITRI_DANHSACH = "qcv-vitri-duyet/vitri-danhsach";
        public const string QCV_VITRI_LUUMUC = "qcv-vitri-duyet/vitri-luumuc";
        public const string QCV_DUYETHT_LAY = "qcv-vitri-duyet/duyet-lay";
        public const string QCV_DUYETHT_GAN = "qcv-vitri-duyet/duyet-gan";
        public const string QCV_DUYETHT_GHIGIO = "qcv-vitri-duyet/duyet-ghigio";
        public const string QCV_DUYETHT_CUATOI = "qcv-vitri-duyet/duyet-cuatoi";
        public const string QCV_DUYETHT_NHANH = "qcv-vitri-duyet/duyet-nhanh";
        public const string QCV_DUYETHT_TRALAI = "qcv-vitri-duyet/tra-lai";
        public const string QCV_SUA_NGAYHT = "qcv-vitri-duyet/sua-ngay-ht";   // 11/12/2026: điều chỉnh ngày hoàn thành
        public const string QCV_SAO_LAY = "qcv-vitri-duyet/sao-lay";   // 06/12/2026: chấm sao công việc
        public const string QCV_NHANDIEN = "qcv-vitri-duyet/nhan-dien";   // 15/12/2026: ưu tiên · độ khó · tác động
        public const string QCV_SAO_LUU = "qcv-vitri-duyet/sao-luu";
        public const string QCV_DUYET_MOI_CUATOI = "qcv-vitri-duyet/duyet-moi-cuatoi";
        public const string QCV_DUYET_MOI = "qcv-vitri-duyet/duyet-moi";
        public const string QCV_DUYET_CHITIET = "qcv-vitri-duyet/duyet-chitiet";
        public const string QCV_GIO_CUATOI = "qcv-vitri-duyet/gio-cuatoi";
        public const string QCV_GIO_NHANH = "qcv-vitri-duyet/gio-nhanh";
        public const string QCV_TEST_CUATOI = "qcv-vitri-duyet/test-cuatoi";
        public const string QCV_TEST_XULY = "qcv-vitri-duyet/test-xuly";
        public const string QCV_DEM_CUATOI = "qcv-vitri-duyet/dem-cuatoi";
        public const string QCV_BINHLUAN_THONGBAO = "qcv-vitri-duyet/binhluan-thongbao";
        public const string GCTD_LOAI_LIST = "giocongtudong/loai-list";   // phase 19: định mức giờ nhập liệu
        public const string GCTD_LOAI_LUU = "giocongtudong/loai-luu";
        public const string GCTD_LOAI_XOA = "giocongtudong/loai-xoa";
        public const string GCTD_CAUHINH = "giocongtudong/cauhinh";
        public const string GCTD_CAUHINH_LUU = "giocongtudong/cauhinh-luu";
        public const string KT_GHISO_HOADON = "ketoan/ghiso-hoadon";  // phase 14: ghi sổ hóa đơn theo nhóm doanh thu
        public const string KT_QUANTRI = "ketoan/quantri";            // phase 14: doanh thu – chi phí theo khách hàng / nhóm doanh thu
        public const string KT_NHOMDT_LIST = "ketoan/nhomdt-list";    // phase 15: danh mục nhóm doanh thu
        public const string KT_NHOMDT_LUU = "ketoan/nhomdt-luu";
        public const string KT_NHOMDT_XOA = "ketoan/nhomdt-xoa";
        // CRM tối thiểu (30/11/2026) — bảng KH_COHOI/KH_CHAMSOC sẵn có
        public const string CRM_DANHMUC = "crm/danh-muc";
        // Giai đoạn 2 (30/11/2026)
        public const string DV_HEATMAP = "dichvu/nguonluc-heatmap";
        public const string DV_HELPDESK = "dichvu/helpdesk-list";
        public const string DV_HELPDESK_PHANHOI = "dichvu/helpdesk-phanhoi";
        public const string DV_THUEBAO = "dichvu/thuebao";
        public const string HD_XUAT_THUE_BAO = "hoadon/xuat-thue-bao";
        public const string DV_TAO_CONGVIEC = "dichvu/helpdesk-tao-congviec";
        public const string DV_GOIGIO = "dichvu/goigio";
        public const string KT_PHANBO_DOANHTHU = "ketoan/phanbo-doanhthu";
        public const string CRM_COHOI_LIST = "crm/cohoi-list";
        public const string CRM_COHOI_CHITIET = "crm/cohoi-chitiet";
        public const string CRM_COHOI_SAVE = "crm/cohoi-save";
        public const string CRM_COHOI_CHUYEN = "crm/cohoi-chuyen";
        public const string CRM_COHOI_DELETE = "crm/cohoi-delete";
        public const string CRM_CHAMSOC_SAVE = "crm/chamsoc-save";
        // Phase 4: TSCĐ/CCDC + khấu hao, giá thành theo dự án, BCTC (CĐKT/KQKD/LCTT)
        public const string KT_TSCD_LIST = "ketoan/tscd-list";
        public const string KT_TSCD_SAVE = "ketoan/tscd-save";
        public const string KT_TSCD_DELETE = "ketoan/tscd-delete";
        public const string KT_GIATHANH = "ketoan/giathanh";
        public const string KT_BCTC = "ketoan/bctc";          // ?loai=CDKT|KQKD|LCTT
        public const string KT_KHAUHAO_GHISO = "ketoan/khauhao-ghiso";  // sinh bút toán khấu hao kỳ
        public const string KT_KETCHUYEN = "ketoan/ketchuyen";          // kết chuyển cuối kỳ 5/6/7/8 -> 911 -> 421
        public const string KT_TSCD_SYNC = "ketoan/tscd-sync";          // đồng bộ từ phân hệ Quản lý tài sản (bảng TAISAN)
        #endregion


        public const string PHUCAPKY_GETLIST = "ThongTinNhanSu/phucapky-getlist";
        public const string PHUCAPKY_SAVE = "ThongTinNhanSu/phucapky-save";

        // === Bo sung hang tu nhanh 360/ke toan (khi gop, controller co san can) ===
        public const string TAIKHOAN_GETTHONGKENHATKY = "taikhoan/get-thong-ke-nhatky";
        
        public const string BANGLUONGCHINHLY_CHOTBANGLUONG = "BangLuongChinhLy/chot-bang-luong";
        public const string BANGLUONGCHINHLY_MOKHOA = "BangLuongChinhLy/mo-khoa-bang-luong";
        public const string THONGKESOGIOCONGCANHBAODUYET = "thongkesogiocong/canh-bao-duyet";
        // ===== Nguoi ky bieu mau (point-in-time) =====
        public const string NGUOIKY_GETLIST = "NguoiKy/get-list";
        public const string NGUOIKY_GETNHANSU = "NguoiKy/nhansu";
        public const string NGUOIKY_GETHIEULUC = "NguoiKy/get-hieuluc";
        public const string NGUOIKY_SAVE = "NguoiKy/save";
        public const string NGUOIKY_DELETE = "NguoiKy/delete";
        // ===== Dieu chinh bang luong (co theo doi + phuc hoi) =====
        public const string LUONGDIEUCHINH_SAVE = "LuongDieuChinh/save";
        public const string LUONGDIEUCHINH_GETLIST = "LuongDieuChinh/get-list";
        public const string LUONGDIEUCHINH_RESTORE = "LuongDieuChinh/restore";
        public const string LUONGDIEUCHINH_IMPORT = "LuongDieuChinh/import";
        // Thuế TNCN đầy đủ (30/11/2026): api/thuetncn/{thao-tác} — du-lieu, tinh, sua-dong, chot, mo-chot, npt-*, doi-tuong-luu, to-khai, quyet-toan
        public const string THUETNCN = "thuetncn/";
    }
}
#endregion
