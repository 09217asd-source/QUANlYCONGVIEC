# Tra cứu mã nguồn theo nhóm nghiệp vụ

Đã lập chỉ mục 320 tệp C# trong [thư mục controller BE](../PROJECTBASE/BE/Controllers), gồm 191 tệp có đuôi `Controller.cs`, 128 tệp mở rộng lớp `partial` và 1 tệp báo cáo lợi nhuận có tên khác quy ước. Mỗi tệp xuất hiện một lần trong các nhóm P00–P16. Phần cuối chỉ dẫn thêm cho P04 và P17–P20.

Các tệp mở rộng được xếp theo lớp chính. Một lớp có thể tham gia nhiều quy trình. Cột phương thức giúp tìm mã, có thể gồm cả hàm hỗ trợ hoặc thiếu phương thức có khai báo đặc biệt. Xem nguồn đối chiếu của từng sơ đồ và các biên bản để biết những điều kiện đã kiểm tra trực tiếp.

## P00 · 6 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [PingController.cs](../PROJECTBASE/BE/Controllers/BASE/PingController.cs) | Post |
| [UploadFileController.cs](../PROJECTBASE/BE/Controllers/BASE/UploadFileController.cs) | Post, XemPdf, Remove, GetListFileUpload, RemoveFileUpload |
| [BaseController.cs](../PROJECTBASE/BE/Controllers/BaseController.cs) | LogInfo, LogError, LogWarn, GetInsertMessage, GetUpdateMessage, GetDeleteMessage, GetIPAddress, Write, GetPathWithRefType, ActivateOptions |
| [UploadFileController.AnhNho.cs](../PROJECTBASE/BE/Controllers/BASE/UploadFileController.AnhNho.cs) | AnhNho |
| [UploadFileController.NanTaiLieu.cs](../PROJECTBASE/BE/Controllers/BASE/UploadFileController.NanTaiLieu.cs) | NanQuyen, NanMo, NanTrang, NanGoc, NanXemTruoc, NanLuu, NanPhienBan, NanPhucHoi |
| [UploadFileController.XemTaiLen.cs](../PROJECTBASE/BE/Controllers/BASE/UploadFileController.XemTaiLen.cs) | XemPdfTaiLen |

## P01 · 32 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [CaiDatBaoMatController.cs](../PROJECTBASE/BE/Controllers/HETHONG/CaiDatBaoMatController.cs) | GetSessionTime, GetByPost, Update, GetListBlockIP, UpdateBlockIP |
| [CauHinhHeThongController.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.cs) | GetByPost, Update, HuongDanGetList, HuongDanGetByMa, HuongDanSave, HuongDanDelete, HuongDanKhoiPhuc, HuongDanPhienBan |
| [LicenseController.cs](../PROJECTBASE/BE/Controllers/HETHONG/LicenseController.cs) | TrangThaiMoi, KiemKichHoat |
| [MenuController.cs](../PROJECTBASE/BE/Controllers/HETHONG/MenuController.cs) | GetListPaging, GetAll, GetById, GetByPost, Insert, Update |
| [NhomQuyenController.cs](../PROJECTBASE/BE/Controllers/HETHONG/NhomQuyenController.cs) | GetList, GetAll, GetById, GetByPost, Insert, Update, GetAllForCombobox, GetAllParentForCombobox |
| [TaiKhoanController.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.cs) | Login, GetById, IsTruongPhong, GetByPost, GetPhongBanId, GetByUsername, GetInfo, Insert, CapNhatChuKy, Update, CapNhatInfo, Delete, DeleteList, GetListPaging, ChangePassword, GetListMenu, GetPhanQuyen, GetListNhatKy, GetListNhatKyTruyCap, GetListNhatKyThaoTac, GetThongKeNhatKy, GetAllForCombobox, GetAllForComboboxWithCaNhan, GetAllForCombobox_HoTen, GetAllForComboboxCongViec, GetAllForComboboxDonVi, GetAllForComboboxTrangThai, GetComboBoxNguoiQuanLy, GetComboBoxNguoiThuHien, GetComboBoxSinhNhat, GetAllByPhongBanId, GetAllForComboboxNguoiChuTri, GetAllForComboboxChuDauTu, GetList_Combobox_FromDate, GetListTaiKhoanFromDateCV, GetListPagingQuanLy, GetInfoUser, GetListTaiKhoan, GetTaiKhoanNguoiThucHienFromDuAn, GetTaiKhoanNguoiKiemTraFromDuAn, GetTaiKhoanAssignToFromDuAn, GetTaiKhoanNguoiThucHienTaoMoiFromDuAn, GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn, CapNhatUyQuyenQuanLy, DeleteUyQuyenQuanLy, DanhSachTaiKhoanUyQuyenQuanLy, GetListComboboxInsertUQ, GetTaiKhoanNguoiKiemTraFromChiTietCongViec, GetLanhDaoByUserName, OnlineHeartbeat, OnlineRoiDi, OnlineThongKe, GetDonViCuaToi, ChuyenDonVi, GetDonViTaiKhoan, LuuDonViTaiKhoan |
| [TheoDoiSuDungController.cs](../PROJECTBASE/BE/Controllers/HETHONG/TheoDoiSuDungController.cs) | Ghi, GoiY, CaiDatVung, ThongKe |
| [VaiTroController.cs](../PROJECTBASE/BE/Controllers/HETHONG/VaiTroController.cs) | GetListPaging, GetById, InsertCopy, GetByPost, Insert, Update, DeleteList, GetAllForCombobox, GetListPhanQuyenVaiTro, PostPhanQuyenVaiTro |
| [CauHinhHeThongController.BanQuyen.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.BanQuyen.cs) | BanQuyenTrangThai |
| [CauHinhHeThongController.CapNhat.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.CapNhat.cs) | CapNhatLay, CapNhatDaXem, TbnDoiTuong, TbnCuaToi, TbnDaDoc, TbnDaGui, TbnQuyenLay, TbnQuyenLuu, TbnThuHoi, TbnGui, XqChucNang, XqDanhSach, XqHuy, XqGui, XqXuLy |
| [CauHinhHeThongController.Chung.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.Chung.cs) | ChungDoc, ChungLuu, ChungDv, NgayLeDoc, ChungChuaChi |
| [CauHinhHeThongController.DanhGia.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.DanhGia.cs) | DgMo, DgGui, DgDanhSach, DgThongKe, DgChiTiet, DgAnh, DgXuLy |
| [CauHinhHeThongController.DanhMucThemNhanh.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.DanhMucThemNhanh.cs) | DmThemNhanh |
| [CauHinhHeThongController.DuyetChung.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.DuyetChung.cs) | DcDs, DcXem, DcTrangThai, DcDuyet, DcTraLai, DcGuiLai |
| [CauHinhHeThongController.SoDoQuyen.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.SoDoQuyen.cs) | SoDoQuyen |
| [CauHinhHeThongController.Telegram.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.Telegram.cs) | TelegramCauHinhDoc, TelegramCauHinhLuu, TelegramDangNhap, TelegramDangXuat, TelegramThuLai, TelegramLienKet, TelegramNguoiNhan, TelegramXoa, TelegramGuiBu, TelegramDanhBa, TelegramTuDongBo |
| [CauHinhHeThongController.TepKhongDangNhap.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TepKhongDangNhap.cs) | TepKhongDangNhap |
| [CauHinhHeThongController.TimToanCuc.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TimToanCuc.cs) | TimToanCuc |
| [CauHinhHeThongController.TroLy.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLy.cs) | TroLyAiHoi |
| [CauHinhHeThongController.TroLyChamCong.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLyChamCong.cs) | TroLyAiChamCong |
| [CauHinhHeThongController.TroLyCongCu.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLyCongCu.cs) | O, B |
| [CauHinhHeThongController.TroLyHoiDap.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLyHoiDap.cs) | Ma, CheTen, TraTen, TroLyHoiDap |
| [CauHinhHeThongController.TroLyTachViec.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLyTachViec.cs) | TroLyAiTachViec |
| [CauHinhHeThongController.TroLyTim.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.TroLyTim.cs) | TroLyAiGiongNoi, TroLyAiTim |
| [CauHinhHeThongController.Zalo.cs](../PROJECTBASE/BE/Controllers/HETHONG/CauHinhHeThongController.Zalo.cs) | ZaloWebhook, ZaloWebhookKiem, ZaloCauHinhDoc, ZaloCauHinhLuu, ZaloKiemTra, ZaloLamMoi, ZaloHopThu, ZaloLienKet |
| [TaiKhoanController.CeoAdmin.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.CeoAdmin.cs) | CeoResetMatKhauAdmin, CeoXemMatKhauAdmin |
| [TaiKhoanController.GiaoDien.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.GiaoDien.cs) | GiaoDienLuu, GiaoDienDs, NguoiQuanLyDsTatCa |
| [TaiKhoanController.Google.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.Google.cs) | GoogleCauHinh, GoogleXacThuc, GoogleDangNhapPhieu, GoogleLienKet, GoogleTrangThai, GoogleHuy, GoogleDs, GoogleHuyAdmin, GoogleCauHinhDoc, GoogleCauHinhLuu, GoogleCauHinhKiemTra |
| [TaiKhoanController.LanhDaoDonVi.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.LanhDaoDonVi.cs) | LddvChon, LddvDs, LddvGan, LddvBo, LddvLs |
| [TaiKhoanController.QuanTri.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.QuanTri.cs) | ResetMatKhauAdmin, XemMatKhauTam, KhoaMo, KhoaTheoNghi, DongBoTuNS, RaSoatTrung, GanLaiNSGoiY, GanLaiNS |
| [TaiKhoanController.UyQuyen.cs](../PROJECTBASE/BE/Controllers/HETHONG/TaiKhoanController.UyQuyen.cs) | UyQuyenDanhSach, UyQuyenChiTiet, UyQuyenLuu, UyQuyenThuHoi, UyQuyenQuyenCuaToi, UyQuyenTaiKhoan, UyQuyenNhatKy, UyQuyenBatLamThay, UyQuyenTatLamThay, GetLamThayThongTin |
| [VaiTroController.TraCuu.cs](../PROJECTBASE/BE/Controllers/HETHONG/VaiTroController.TraCuu.cs) | TraCuuDanhMuc, TraCuuNguoi, TraCuuAiCoQuyen, TraCuuTaiKhoan, ChepQuyen, ChepQuyenPhucHoi, GanVaiTro, QuyenRieng, QuyenRiengLuu, QuyenRiengPhucHoi, QuyenRiengDanhSach, NhomQuyenLuu, NhomQuyenPhucHoi, NhomQuyenLichSu, MacDinhDoc, MacDinhGhi, MauViTriDanhSach, MauViTriAp, RaSoatVaiTro, SuaVaiTro, SuaVaiTroPhucHoi, ChepQuyenLichSu, TraCuuMaTran, TraCuuQuyen, SapXepDoc, SapXepLuu, SapXepPhucHoi, SapXepNhom, TraCuuTrungLap, PhanQuyenLuuLo, TaiKhoanQuyenDs, PhanQuyenNhatKy, SysMenuDanhSach, VaiTroDemTaiKhoan, NhomMau |

## P02 · 49 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [CaLamViecController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/CaLamViecController.cs) | GetAllForCombobox, DanhSach, Them, Sua, Xoa |
| [ChucDanhController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/ChucDanhController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox, GetAllForCombobox_GroupNhomChucDanh |
| [ChucVuController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/ChucVuController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, GetListVTVLDropDown, GetChucVuLuongInfo |
| [ChuDauTuController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/ChuDauTuController.cs) | GetList, GetById, GetByPost, Insert, Update, Gop, LogoList, LogoTheoDuAn, LogoLuu, DeleteList, GetAllForCombobox |
| [ChungLoaiTaiSanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/ChungLoaiTaiSanController.cs) | GetAllForCombobox, DanhSach, Them, Sua, Xoa |
| [CongViecController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/CongViecController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [CongViecTrongGiaiDoanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/CongViecTrongGiaiDoanController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllCombobox, GetAllComboboxByGiaiDoan, GetCongViecGiaiDoan, GetByPostFromGiaiDoan |
| [DanhHieuKhenThuongController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DanhHieuKhenThuongController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [DanhMucChungController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DanhMucChungController.cs) | Chay |
| [DanTocController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DanTocController.cs) | GetAllForCombobox, DanhMucDon |
| [DonViController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DonViController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, GetAllForCombobox_QuanLy |
| [DonViTinhController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DonViTinhController.cs) | GetAllForCombobox, DanhMucDon |
| [GiaiDoanDuAnController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/GiaiDoanDuAnController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, GetAllModelForCombobox, GetAllComboBoxNew, GetAllGiaiDoan, GetAllGiaiDoanNew |
| [HangHoaController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/HangHoaController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [HangSanXuatController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/HangSanXuatController.cs) | GetListPaging, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [HeSoLuongController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/HeSoLuongController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [HinhThucDaoTaoController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/HinhThucDaoTaoController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [HinhThucKhenThuongController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/HinhThucKhenThuongController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [KEHOACHMAU_CHITIETController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/KEHOACHMAU_CHITIETController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [KEHOACHMAUController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/KEHOACHMAUController.cs) | GetList, GetById, GetByPost, Insert, InsertCopy, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiChiPhiController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiChiPhiController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [LoaiCongViecController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiCongViecController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiDuAnController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiDuAnController.cs) | GetAllForCombobox, DanhMucDon |
| [LoaiHangHoaController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiHangHoaController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [LoaiHopDongController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiHopDongController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiHopDongLaoDongController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiHopDongLaoDongController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [LoaiHoSoController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiHoSoController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiPhepController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiPhepController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [LoaiTaiChinhController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiTaiChinhController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiTaiKhoanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiTaiKhoanController.cs) | GetListPaging, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LoaiTaiSanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LoaiTaiSanController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [LyDoController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/LyDoController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, GetAllForCombobox_chi |
| [MoiQuanHeController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/MoiQuanHeController.cs) | GetAllForCombobox, DanhMucDon |
| [NganHangController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/NganHangController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [NhaCungCapController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/NhaCungCapController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [NhomChucDanhController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/NhomChucDanhController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox |
| [NoiLamViecChinhLyController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/NoiLamViecChinhLyController.cs) | GetAllForCombobox, DanhMucDon |
| [PHANLOAITHUCHIController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/PHANLOAITHUCHIController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [PhongBanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/PhongBanController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, RangBuoc, LichSu, PhucHoi, PhucHoiLS, GetAllForCombobox, GetAllForCombobox_GroupDonVi, GetAllForComboboxWithDonVi, GetAllForComboboxWithCaNhan, GetListPhongBanFromDateCV, GetListPhongBan, GetAllForCombobox_QuanLy |
| [PhuongXaController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/PhuongXaController.cs) | GetListPaging, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [QuanHuyenController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanHuyenController.cs) | GetListPaging, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [QuocTichController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuocTichController.cs) | GetAllForCombobox, DanhMucDon |
| [TAIKHOANCHUYENController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TAIKHOANCHUYENController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [TaiKhoanKeToanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TaiKhoanKeToanController.cs) | GetAllCombobox |
| [TinhThanhController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TinhThanhController.cs) | GetListPaging, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [TonGiaoController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TonGiaoController.cs) | GetAllForCombobox, DanhMucDon |
| [TrangThaiTaiSanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TrangThaiTaiSanController.cs) | GetAllForCombobox |
| [CongViecController.QuyDoi.cs](../PROJECTBASE/BE/Controllers/DANHMUC/CongViecController.QuyDoi.cs) | QuyDoiXem, QuyDoiGhi |
| [TinhThanhController.DiaGioi.cs](../PROJECTBASE/BE/Controllers/DANHMUC/TinhThanhController.DiaGioi.cs) | DiaGioi |

## P03 · 30 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [CayDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/CayDuAnController.cs) | GetListDuAn |
| [CrmController.cs](../PROJECTBASE/BE/Controllers/DUAN/CrmController.cs) | DanhMuc, CoHoiList, CoHoiChiTiet, CoHoiSave, CoHoiChuyen, CoHoiDelete, ChamSocSave, BgList, BgChiTiet, BgSave, BgTrangThai, BgChapNhan, BgDonVi, BgInLuu, BgDonViLuu, BgTuDuAn, KeHoachMau |
| [DauThauHopDongController.cs](../PROJECTBASE/BE/Controllers/DUAN/DauThauHopDongController.cs) | OnActionExecuting, OnActionExecuted, GetListLoaiHopDong, GetListGoiThau, SaveGoiThau, DeleteGoiThau, GetListHopDong, GetAllGoiThau, GetAllHopDong, SaveHopDong, DeleteHopDong, GetListPhuLuc, SavePhuLuc, DeletePhuLuc, GetListDotThanhToan, SaveDotThanhToan, LapDotTM, GetDotTheoDuAn, DeleteDotThanhToan |
| [DichVuController.cs](../PROJECTBASE/BE/Controllers/DUAN/DichVuController.cs) | Heatmap, Helpdesk, HelpdeskPhanHoi, ThueBao, TaoCongViec, GoiGio |
| [DuToanController.cs](../PROJECTBASE/BE/Controllers/DUAN/DuToanController.cs) | GetListDuToan, SaveDuToan, DeleteDuToan, GetListHangMuc, SaveHangMuc, DeleteHangMuc |
| [KeHoachVonController.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachVonController.cs) | GetListKeHoachVon, SaveKeHoachVon, DeleteKeHoachVon, GetListGiaiNgan, SaveGiaiNgan, DeleteGiaiNgan |
| [MaDuAnTuDongController.cs](../PROJECTBASE/BE/Controllers/DUAN/MaDuAnTuDongController.cs) | TuDong |
| [NoiDungYeuCauController.cs](../PROJECTBASE/BE/Controllers/DUAN/NoiDungYeuCauController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllDoUuTienForCombobox, GetAllTinhTrangForCombobox, GetAllPhanHeForCombobox, GetAllPhongBanForCombobox |
| [QuanLyDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs) | PhuongAn, CauHinhHopDong, LuuCauHinh, ChiPhiCacDuAn, ChiPhiDuAn, KeHoachDuLieu, KeHoachDocTep, LuuKeHoach, ViTri, BanDoChuDauTu, LuuToaDoChuDauTu, ViTriThongKe, DemTep, TepTatCa, TepTimDoiTuong, TepGan, TepXoa, TepXoaVinhVien, TepPhucHoi, TepDaXoaTheo, TepPhucHoiGoc, TepBoGan, DuAnLoai, DuAnLoaiLuu, TepLienKet, TepDsChiaSe, TepDaXem, TepNhacXem, TepLichSuChiaSe, TepDb, QuyTrinh, QuyTrinhMau, QuyTrinhTongHop, LuuQuyTrinh, LuuMauQuyTrinh, ApDungQuyTrinh, GetListCongViecDuAnFromBuoc, GetAllBuocDuAn, GetList, GetThongKeTrangThaiDuAn, GetById, GetByPost, Insert, InsertAddNew, Update, UpdateNhanSuDuAn, Delete, KiemTraXoa, DeleteList, GetAllComboBoxNew, GetAllComboBox, GetAllTrangThaiComboBox, GetTongDuAnTheoTungGiaiDoan, GetListFolderDuAn, GetListFolderGroup, GetListFolderCongViec, GetListFolderFile, GetListDuAn, GetChuDauTu, GetNguoiChuTri, GetBuoc, GetListDuAnTheoBuoc, GetAllComboBoxByCurrentUser, GetListGioCongTheoViTriViecLam, GetTimelineGiaiDoan, GetProjectCardDto, GetProjectCardCounts, GetBoardTimeline, GetTimelineGroupNgay, GetTimelineGroupNgayDetail, GetTimelineGroupNgayAllDetail, GetCongViecStatusOptionsDuAn, GetCongViecStatusOptionsDuAnListCongViec, GetListLapKeHoach, GetAllNamDuAn, GetAllNguoiChuTri, GetLisUserThamGiaDuAn, GetProjectInfoAsync, GetSummaryAsync, GetStageKpisAsync, GetTaskListAsync, GetTaskDetailsAsync, GetDashboardAsync, GetAnalyticsDashboardAsync, GetOverviewAsync, GetProjectsAsync, GetStagesAsync, GetMembersAsync, GetRisksAsync, GetTrendsAsync, GetExt, SaveExt, DeleteExt, VerifyProjectExtraKey, GetDashboardNhanSu |
| [TheoDoiDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/TheoDoiDuAnController.cs) | PhuongAn, CauHinhHopDong, LuuCauHinh, ChiPhiCacDuAn, ChiPhiCongKhai, ChiPhiDuAn, QuyTrinh, QuyTrinhMau, SoDo, BanDoChuDauTu, LuuToaDoChuDauTu, QuyTrinhTongHop, LuuQuyTrinh, LuuMauQuyTrinh, ApDungQuyTrinh, HoSo, HoSoTongHop, ApDungHoSo, BoHoSo, LuuTepHoSo, XoaTepHoSo, HoSoMau, LuuHoSoMau, XoaHoSoMau, TaoMauGoiY, HoSoMauPhienBan, HoSoMauKhoiPhuc, GetListCongViecDuAnFromBuoc, GetAllBuocDuAn, GetList, GetThongKeTrangThaiDuAn, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllComboBoxNew, GetAllComboBox, GetTongDuAnTheoTungGiaiDoan, GetListFolderDuAn, GetListFolderGroup, GetListFolderCongViec, GetListFolderFile, GetListDuAn, GetChuDauTu, GetNguoiChuTri, GetBuoc, GetListDuAnTheoBuoc, GetAllComboBoxByCurrentUser, GetListGioCongTheoViTriViecLam, GetTimelineGiaiDoan |
| [QuanLyDuAnController.AiChiaDot.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.AiChiaDot.cs) | HopDongAiChiaDot |
| [QuanLyDuAnController.AnhDaiDien.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.AnhDaiDien.cs) | AnhDs, AnhLs, AnhQuyen, AnhLuu, AnhGo, AnhPhucHoi |
| [QuanLyDuAnController.BaoCao.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.BaoCao.cs) | BaoCaoCauHinh |
| [QuanLyDuAnController.CapNhat4Tab.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.CapNhat4Tab.cs) | BoSungDoc, BoSungMa, BoSungKhach, BoSungLuu, KhthNguonLucDoc, KhthNguonLucNhanSu, KhthNguonLucLichSu, KhthNguonLucLuu, KhthNguonLucPhucHoi, KhthDuyet |
| [QuanLyDuAnController.ChiPhiSoSanh.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.ChiPhiSoSanh.cs) | ChiPhiSoSanhDoc, ChiPhiSoSanhLichSu, ChiPhiSoSanhChia |
| [QuanLyDuAnController.ChuTri.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.ChuTri.cs) | ChuTriCuaToi, ChuTriMa, CoVaoDanhSachChuTri |
| [QuanLyDuAnController.GiaTriHopDong.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.GiaTriHopDong.cs) | HopDongGiaTriDoc, HopDongGiaTriLichSu, HopDongGiaTriLuu, HopDongGiaTriPhucHoi |
| [QuanLyDuAnController.KeHoachAi.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.KeHoachAi.cs) | KhthAi |
| [QuanLyDuAnController.KeHoachThucHien.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.KeHoachThucHien.cs) | KhthDoc, KhthLichSu, KhthLuu, KhthPhucHoi, KhthChiLuu, KhthChiLichSu, KhthChiPhucHoi, KhthPhienBanDoc, KhthPhienBanGhi, KhthMauDs, HopDongThoiHanDoc, HopDongThoiHanLuu |
| [QuanLyDuAnController.KichBanTest.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.KichBanTest.cs) | KbtDoc, KbtGhi |
| [QuanLyDuAnController.MaChamCong.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.MaChamCong.cs) | Thành phần dùng chung, xem nội dung lớp |
| [QuanLyDuAnController.NguoiThamGia.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.NguoiThamGia.cs) | NguoiThamGiaChiTiet |
| [QuanLyDuAnController.NhatKyThaoTac.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.NhatKyThaoTac.cs) | NhatKyThaoTac |
| [QuanLyDuAnController.PhamVi.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.PhamVi.cs) | SuaDuocCuaToi |
| [QuanLyDuAnController.PhanLoai.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.PhanLoai.cs) | LuuPhanLoai |
| [QuanLyDuAnController.QuyenPhanCong.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.QuyenPhanCong.cs) | Thành phần dùng chung, xem nội dung lớp |
| [QuanLyDuAnController.TheoDoiPhanCong.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.TheoDoiPhanCong.cs) | TheoDoiPhanCong, ChiTietNhomViecDuAn |
| [QuanLyDuAnController.VaiTro.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.VaiTro.cs) | VaiTroDuAnDoc, VaiTroDuAnGhi, VaiTroDanhMuc |
| [QuanLyDuAnController.VongDoi.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.VongDoi.cs) | VongDoiDoc, VongDoiLuu, VongDoiChiPhi, VongDoiChiPhiGan |
| [QuanLyDuAnController.XemTien.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.XemTien.cs) | Thành phần dùng chung, xem nội dung lớp |

## P04 · 29 tệp

Nhánh quy trình động được kiểm tra riêng trong [ma trận W01](../DPMN_RUTRON/kiemtra_W/MA_TRAN.md).

- [QuyTrinhDongController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuyTrinhDongController.cs) quản lý cấu hình và phiên bản.
- [QuyTrinhDongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuyTrinhDongViecController.cs) xử lý công việc theo quy trình.

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [CongViecLapLaiController.cs](../PROJECTBASE/BE/Controllers/DUAN/CongViecLapLaiController.cs) | DanhSach, DuAn, Luu, Xoa, GoiY, BoQua, BoBoQua, TuViec, SinhNgay |
| [CongViecMoRongController.cs](../PROJECTBASE/BE/Controllers/DUAN/CongViecMoRongController.cs) | TongHop, TomTat, ConDem, ChecklistLuu, ChecklistDanhDau, ChecklistXoa, TheoDoi, ViecTheoDoi, Nhan, NhanGan, Okr, OkrMucTieuLuu, OkrKetQuaLuu, Truong, TruongDinhNghia, TruongGiaTri, Lich, OkrXoa |
| [GioCongTuDongController.cs](../PROJECTBASE/BE/Controllers/DUAN/GioCongTuDongController.cs) | LoaiList, LoaiLuu, LoaiXoa, CauHinh, CauHinhLuu |
| [LichSuCongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/LichSuCongViecController.cs) | GetList |
| [PhanCongDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/PhanCongDuAnController.cs) | GetList, GetByPost, Update |
| [PhanHoi_CongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/PhanHoi_CongViecController.cs) | GetList, GetByPost, GetById, Insert, Update, Delete |
| [QcvViTriDuyetController.cs](../PROJECTBASE/BE/Controllers/DUAN/QcvViTriDuyetController.cs) | PvDemNhanh, BoLocDs, BoLocLuu, BoLocXoa, BanTinNhan, PvDemNhom, UuTien, XlChiTiet, XlCapNhat, XlThemChiTiet, XlTrinhDuyet, XlDoiTrangThai, ViecConDaXoa, XlXoaChiTiet, XlKetQua, XlDinhKem, TongQuanCaNhan, TongQuanCaNhanDs, TongQuanDonVi, TongQuanDuAn, TongQuanCongTy, TongQuanQLDA, VaiNguoiDungApi, TongQuanPhong, QldaTongQuan, QldaDanhSach, QldaThongTinThem, QldaBaoCaoTk, KhoiLuong, ThuVien, ChotKy, ConLai, DonViec, XlGhiGio, ViTriGoiY, ViTriDanhSach, ViTriLuuMuc, ViTriLuu, DuyetLay, DuyetGan, DuyetGhiGio, DuyetNhanh, NhanDien, SaoLay, SaoLuu, SuaNgayHT, TraLai, DuyetMoiCuaToi, DuyetMoi, DuyetChiTiet, GioCuaToi, GioNhanh, TestCuaToi, TestXuLy, DemCuaToi, BinhLuanThongBao, DuyetCuaToi |
| [QuanLiCongViecChiTietController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLiCongViecChiTietController.cs) | GetList, GetByPost, Update |
| [QuanLyCongViec_Loi_TestController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViec_Loi_TestController.cs) | GetListTestLoiThongKe |
| [QuanLyCongViec_LoiController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViec_LoiController.cs) | GetList, GetListThongKe, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetListDuyetCongViecLoi, PheDuyetCongViecTestFixLoi, CapNhatViecTestFixLoi |
| [QuanLyCongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.cs) | GetComboBoxTrangThaiNew, GetListPhanViecCon, GetListChiTiet, GetList, GetListPhanViec, GioCongGetList, GioCongDuyet, DemTabPhanViec, GetListPhanViecFromChuDauTu, GetListChuDauTu, Tong, GetById, GetByPost, LuuViTriTruyCap, Insert, InsertKeHoach, Update, XacNhanNhanh, UpdateKeHoach, Delete, DeleteList, GetAllComboBox, GetAllComboBoxWithDuAN, GetComboBoxTrangThai, GetComboBoxTrangThaiForUserName, GetTongSoCongViec, GetTongSoGioCong, GetAllComboBoxChiTietCongViec, GetComboBoxTrangThaiFromDate, GetThongKeSoGioCongRequestDefault, GetDanhSachCapDuoiDashboard, GetEmployeeSummary, GetEmployeePriorityTasks, GetEmployeeTrend, GetTeamRanking, GetManagerSummary, GetProjectHealth, GetWorkload, GetManagerAlerts, GetThongTinCongViecSauCung, GetListPhanViecDuAn, GetListBaoCao, GetListBaoCaoChiTiet, GetThongTinFromDoiTuong, GetByPostFromKeHoach, GetListCongViecLapKeHoach, GetListBuocThucHien, ImportKeHoachBatch, GetInfoCongViec, GetListDuyetCongViecCon, GetListEditCongViecCon, UpdateCongViecCon, PostCongViecConNew, PheDuyetCongViecCon, XoaCongViecCon, CapNhatTruongViecCon, CapNhatCongViecCon, ThongKeXuLyCongViec, GetLuanChuyenCongViec, GetTreeLuanChuyen, GetChiTietHoatDongDuAn, GetTopbarAsync, TogglePinAsync, MarkReadAsync, SnoozeAsync, GetAdvancedDashboardAsync, GetLoginReminderAsync, GetKanbanBoardAsync, MoveStatusMain, MoveStatusDetail, GetCongViecForEditAsync, MoLaiCongViec, HoanThanhViecChinh, GetLuanChuyenTreeAsync, GetChiTietAsync, GetLoiAsync, GetPhanHoiAsync, SaveCongViecAsync, GiaoViec, SaveChuyenNguoiTest, SaveBaoCaoTestLoi, SaveKetQuaTest, PassTest, GuiTest, BatDauCongViec, TraLoiTest, SaveChiTietAsync, SaveLoiAsync, SavePhanHoiAsync, DuyetViecChiTietAsync, XoaViecChiTietAsync, XoaViecChinhAsync, KetThucCongViecAsync, CapNhatFix, GetFixInfo, GuiLaiTest, MoveStatus, MoveStatusLoi, MoveTaskStatusAsync, ApproveTaskAsync, GetCurrentUserCongViec, GetBoardAsync, GetUsersAsync, GetTaskDetailAsync, CreateChiTietTaskAsync, UpdateStatusAsync, GetDashboardPhanViec, GetProjectHoverPreview, GetLichSuTongHop, GetListDuAnThamGia, GetChiTietDuAnThamGia, GetNhacViecDuKien, DanhDauNhacViecDaXem, GetTepCongViecDuAn, GetCongViecCaNhanViewModel, GetCongViecCaNhanDashboard, GetListNhanSuChamCong |
| [QuanLyDuAn_QuaHanController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAn_QuaHanController.cs) | GetList, GetById, GetByPost, Update, GetAllComboBox |
| [QuanLyDuAn_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAn_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList, GetAllDaiDienDonViForCombobox |
| [QuyTrinhLamViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuyTrinhLamViecController.cs) | Xem trực tiếp tệp nguồn |
| [ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/ThanhPhanThamGiaController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList |
| [TienDoDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/TienDoDuAnController.cs) | GetList |
| [TienDoGanttController.cs](../PROJECTBASE/BE/Controllers/DUAN/TienDoGanttController.cs) | GetListTienDo, SaveTienDo, DeleteTienDo, GetListPhuThuoc, SavePhuThuoc, DeletePhuThuoc |
| [TrangThaiCongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/TrangThaiCongViecController.cs) | GetListCongViec, GetListTrangThai, Update, UpdateCongViecByTrangThai, CheckRole, GetById |
| [XuLyCongViecController.cs](../PROJECTBASE/BE/Controllers/NGHIEPVU/XuLyCongViecController.cs) | GetListTamUng, GetListThanhToanTamUng, GetListDeNghiThanhToanTamUng |
| [PhanCongDuAnController.Quyen.cs](../PROJECTBASE/BE/Controllers/DUAN/PhanCongDuAnController.Quyen.cs) | PhanCongQuyen |
| [QuanLyCongViecController.CuoiThang.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.CuoiThang.cs) | CuoiThangDoc, CuoiThangGhi, CuoiThangQl |
| [QuanLyCongViecController.DanhGia.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.DanhGia.cs) | DanhGiaChiTiet, DanhGiaLuu, DanhGiaCaNhan, DanhGiaNhom |
| [QuanLyCongViecController.DongGopThem.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.DongGopThem.cs) | DongGopThem |
| [QuanLyCongViecController.SoanBaoCao.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.SoanBaoCao.cs) | SoanBaoCaoLenh, SoanBaoCaoAi, SoanBaoCaoXuat |
| [QuanLyCongViecController.TinhTrangPhongBan.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.TinhTrangPhongBan.cs) | TinhTrangPhongBan |
| [QuanLyCongViecController.TuanLamGi.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.TuanLamGi.cs) | TuanLamGi, TuanLamGiAi, TuanLamGiXuat |
| [TienDoDuAnController.BaoCaoTuan.cs](../PROJECTBASE/BE/Controllers/DUAN/TienDoDuAnController.BaoCaoTuan.cs) | BctdDoc, BctdGhi |

## P05 · 23 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [BaoCaoKiemThu_PhamViKiemThuController.cs](../PROJECTBASE/BE/Controllers/DUAN/BaoCaoKiemThu_PhamViKiemThuController.cs) | GetList, Insert, Update, DeleteList |
| [BBKiemPhanMem_DoiTuongKiemTraController.cs](../PROJECTBASE/BE/Controllers/DUAN/BBKiemPhanMem_DoiTuongKiemTraController.cs) | GetList, Insert, Update, DeleteList |
| [BienBanBanGiaoMaNguon_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/BienBanBanGiaoMaNguon_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList |
| [BienBanNghiemThu_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/BienBanNghiemThu_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList |
| [BienBanNghiemThuCaiDat_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/BienBanNghiemThuCaiDat_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList |
| [BienBanXacNhanHDSD_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/DUAN/BienBanXacNhanHDSD_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList |
| [CayHoSoDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/CayHoSoDuAnController.cs) | GetListDuAn, GetListLoaiHoSoByDuAnId, GetListTaiLieu, GetTatCaTep |
| [DinhKemController.cs](../PROJECTBASE/BE/Controllers/DUAN/DinhKemController.cs) | GetList, Save, Delete |
| [HoSoDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoDuAnController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetListTepDinhKem, InsertTepDinhKem, UpdateTepDinhKem, DeleteListTepDinhKem, ExportExcel |
| [HoSoKyThuatController.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoKyThuatController.cs) | Export |
| [HoSoRuiRoController.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoRuiRoController.cs) | GetListHoSo, SaveHoSo, DeleteHoSo, GetListNhatKy, SaveNhatKy, DeleteNhatKy, GetListRuiRo, SaveRuiRo, DeleteRuiRo |
| [KeHoachVanHanhThuNghiem_QuyetDinhNghiDinhController.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachVanHanhThuNghiem_QuyetDinhNghiDinhController.cs) | GetList, Insert, Update, DeleteList |
| [KichBanVanHanhThuNghiem_KeHoachHopDongController.cs](../PROJECTBASE/BE/Controllers/DUAN/KichBanVanHanhThuNghiem_KeHoachHopDongController.cs) | GetList, Insert, Update, DeleteList |
| [NangLucNhaThau_DoiTuongKiemTraController.cs](../PROJECTBASE/BE/Controllers/DUAN/NangLucNhaThau_DoiTuongKiemTraController.cs) | GetList, Insert, Update, DeleteList |
| [NghiemThuController.cs](../PROJECTBASE/BE/Controllers/DUAN/NghiemThuController.cs) | GetListNghiemThu, SaveNghiemThu, DeleteNghiemThu, GetListChiTiet, SaveChiTiet, DeleteChiTiet |
| [QuanLyDuAn_DieuKienTrienKhaiController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAn_DieuKienTrienKhaiController.cs) | GetList, Insert, Update, DeleteList |
| [QuanLyVanBanController.cs](../PROJECTBASE/BE/Controllers/DUAN/QuanLyVanBanController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, Getallcombobox, Chuyen, LuanChuyen, CapNhatLuanChuyen |
| [VatTuThietBiPhanMem_DoiTuongKiemTraController.cs](../PROJECTBASE/BE/Controllers/DUAN/VatTuThietBiPhanMem_DoiTuongKiemTraController.cs) | GetList, Insert, Update, DeleteList |
| [HoSoMauController.cs](../PROJECTBASE/BE/Controllers/NGHIEPVU/HoSoMauController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetListBieuMau, InsertBieuMau, UpdateBieuMau, DeleteListBieuMau |
| [HoSoDuAnController.HoSoChung.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoDuAnController.HoSoChung.cs) | HoSoChungDs, HoSoHanDoc, HoSoHanGhi, LuuTruDoc, LuuTruGhi |
| [HoSoDuAnController.KhoHoSo.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoDuAnController.KhoHoSo.cs) | KhoHoSo, KhoHoSoThem |
| [HoSoDuAnController.QuyetToan.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoDuAnController.QuyetToan.cs) | HsqtDs, HsqtDoc, HsqtNguon, HsqtLuu |
| [HoSoDuAnController.TheoDoi.cs](../PROJECTBASE/BE/Controllers/DUAN/HoSoDuAnController.TheoDoi.cs) | HoSoTheoDoiDoc, HoSoTheoDoiGhi, HoSoTheoDoiQuanLy |

## P06 · 27 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [CayDuAn_ChiPhiController.cs](../PROJECTBASE/BE/Controllers/DUAN/CayDuAn_ChiPhiController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList |
| [ChiPhiDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.cs) | GetList, GetByPost, GetDuAnByIdNew, GetComboBoxDuAnCoKeHoachDaDuyet, ExportNew, CapNhatChiPhi, GetListTuChi, GetTuChiByPost, InsertTuChi, UpdateTuChi, DeleteListTuChi |
| [DashboardTaiChinhController.cs](../PROJECTBASE/BE/Controllers/DUAN/DashboardTaiChinhController.cs) | GetAll |
| [GhiNhanChiPhiThucTeDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/GhiNhanChiPhiThucTeDuAnController.cs) | GetList, GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList, GetById, GetByPost, InsertOrUpdate, GetDongKeHoachById, GetDongKeHoachForCombobox, DeleteList, DeleteListChiTiet |
| [KeHoachChiPhiController.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetComboboxDuAnChuaCoKeHoach, GuiDuyet, Duyet, DeNghiDieuChinh, GetListPhienBan, Export |
| [ChiPhiDuAnController.CanhBao.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.CanhBao.cs) | CanhBaoKiemViec, CanhBaoDs, CanhBaoTinh, CanhBaoAi |
| [ChiPhiDuAnController.DinhMuc.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.DinhMuc.cs) | DinhMucMau, DinhMucMauKt, DinhMucMauCv, DinhMucMauLuu, DinhMucHd, DinhMucHdLuu, DinhMucHmLoai, DinhMucCvLoaiLuu, DinhMucHdCv |
| [ChiPhiDuAnController.DoiTac.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.DoiTac.cs) | DoiTac, DoiTacCong |
| [ChiPhiDuAnController.DuTru.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.DuTru.cs) | KhcpDuTruDs, KhcpDuTruTinh, KhcpDuTruTim, KhcpDuTruLichSu, KhcpDuTruSoSanh, KhcpDuTruTienDo, KhcpDuTruLuu, KhcpDuTruPhucHoi |
| [ChiPhiDuAnController.KeHoachCaNhan.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachCaNhan.cs) | TcKeHoachCaNhanDoc, TcKeHoachCaNhanGhi, TcKeHoachCaNhanDuyet |
| [ChiPhiDuAnController.KeHoachNam.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachNam.cs) | TcKeHoachNam, TcKeHoachNamGhi, TcKeHoachPhong, TcKeHoachPhongGhi |
| [ChiPhiDuAnController.KeHoachNamTongHop.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachNamTongHop.cs) | TcKeHoachNamTongHop |
| [ChiPhiDuAnController.KeHoachTheoDoi.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachTheoDoi.cs) | KhcpDanhSach, KhcpNguon, KhcpNhomChiDs, KhcpNhomChiDsLuong, KhcpNhomChiCt, KhcpNhomChiCtLuong, KhcpCongViec, KhcpGoiY, KhcpLienKet, KhcpCanhBao |
| [ChiPhiDuAnController.KeHoachThu.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachThu.cs) | KhcpThuDs, KhcpThuDuAn, KhcpThuLichSu, KhcpThuLuu, KhcpThuXoa, KhcpThuHoSo, KhcpThuGanPhieu, KhcpThuPhucHoi |
| [ChiPhiDuAnController.KeHoachTrienKhai.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KeHoachTrienKhai.cs) | KhcpKeHoachTrienKhaiWord |
| [ChiPhiDuAnController.Khoan.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.Khoan.cs) | KhcpKhoanDuAn, KhcpKhoanLuu, KhcpKhoanPhucHoi, KhcpKhoanCauHinh, KhcpKhoanCauHinhLuu, KhcpKhoanCanhBao |
| [ChiPhiDuAnController.KhoanTreo.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.KhoanTreo.cs) | KhoanTreoDs, KhoanTreoDuAn |
| [ChiPhiDuAnController.LaiLo.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.LaiLo.cs) | DoiChieuChiPhi, LaiLoGetList, LaiLoPhanBoTrangThai, LaiLoPhanBoTinh, LaiLoPhanBoChot, LaiLoPhanBoMoKhoa, LaiLoNguonLuc, LaiLoNhacHoaDon, LaiLoXacNhanHoaDon, LaiLoHopDongLich, LaiLoHopDongLichSave, LaiLoChiPhiDinhKy, LaiLoChiPhiDinhKySave, LaiLoChiPhiDinhKyDelete, LaiLoTyGiaSave, DieuHanhTongHop, DieuHanhGuiNhac, DieuHanhSua, DieuHanhLichSu, DieuHanhPhucHoi, ChiThuongDanhSach, ChiThuongChiTiet, ChiThuongLuu, ChiThuongLichSu, ChiThuongPhanBo, ChiThuongCongKhai, TaiChinhCaNhan, TaiChinhPhong |
| [ChiPhiDuAnController.LapNhanh.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.LapNhanh.cs) | KhcpLapNhanhMau, KhcpLapNhanhDong, KhcpLapNhanhChamCong, KhcpLapNhanhLuong |
| [ChiPhiDuAnController.PhanBoCP.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.PhanBoCP.cs) | PhanBoCP |
| [ChiPhiDuAnController.QuanTri.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.QuanTri.cs) | QuanTriDuAnCv, QuanTriDuAn, QuanTriDuAnKh, QuanTriNhac, QuanTriNoiBoDs, QuanTriNoiBoLuu, QuanTriCapBacDs, QuanTriCapBacLuu, QuanTriRncDs, QuanTriRncLuu, QuanTriKiemGio, QuanTriLyDoLuu, QuanTriGiaiTrinhDs, QuanTriGiaiTrinhLuu, QuanTriTienDoLuu, QuanTriLyDoBaoCao, QuanTriLoiLoBaoCao, QuanTriCoCauDoc, QuanTriCoCauLuu, QuanTriCoCauChuanDoc, QuanTriCoCauChuanLuu, QuanTriPhanLoaiDs, QuanTriPhanLoaiLuu, QuanTriPhanLoaiTatCa, QuanTriCoDs, QuanTriGoiKhoanDoc, QuanTriGoiKhoanLuu |
| [ChiPhiDuAnController.TamUng.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.TamUng.cs) | KhcpTamUng |
| [ChiPhiDuAnController.TongQuanTC.cs](../PROJECTBASE/BE/Controllers/DUAN/ChiPhiDuAnController.TongQuanTC.cs) | TongQuanPhanBoPhong, TcTongQuan, TcTongQuanLichSu, TcTongQuanGhi |
| [KeHoachChiPhiController.Duyet.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.Duyet.cs) | Thành phần dùng chung, xem nội dung lớp |
| [KeHoachChiPhiController.LienKet.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.LienKet.cs) | KhcpLienKetKeHoach |
| [KeHoachChiPhiController.PhanCap.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.PhanCap.cs) | PhanCap |
| [KeHoachChiPhiController.ThucHien.cs](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.ThucHien.cs) | KhthDoc, KhthLichSu, KhthLuu, KhthPhucHoi |

## P07 · 29 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [QuanLyChungTuController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyChungTuController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, Getallcombobox_Loaichungtu, Getallcombobox_chungtu |
| [QuanLyDeNghiThanhToan_ChiTietController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyDeNghiThanhToan_ChiTietController.cs) | GetList, Insert, Update, DeleteList |
| [QuanLyDeNghiThanhToanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyDeNghiThanhToanController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, CheckIsTraVe, XetDuyet, GuiChoNguoiTiepTheo, GetAllComboboxForQuanLyChi |
| [QuanLyTamUngController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyTamUngController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, Duyet, GuiChoNguoiTiepTheo, CheckIsTraVe, GetAllComboboxForQuanLyChi, GetList_ChuaHoanUng |
| [QuanLyThanhToanTamUngChiTietController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyThanhToanTamUngChiTietController.cs) | GetList, Insert, Update, DeleteList, SaoChepChiTietTuTamUng |
| [QuanLyThanhToanTamUngController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyThanhToanTamUngController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, CheckIsTraVe, GetListTamUngChuaDuocSuDung, Duyet, GuiChoNguoiTiepTheo, GetAllComboboxForQuanLyChi |
| [DeXuatMuaHangController.cs](../PROJECTBASE/BE/Controllers/KETOAN/DeXuatMuaHangController.cs) | DanhSach, ChiTiet, DanhMuc, Luu, TrangThai, Xoa |
| [DoiSoatController.cs](../PROJECTBASE/BE/Controllers/KETOAN/DoiSoatController.cs) | GoiY, Ghi |
| [HoaDonController.cs](../PROJECTBASE/BE/Controllers/KETOAN/HoaDonController.cs) | List, KhachHang, Save, Delete, ThueKe, XuatTuDot, XuatThueBao |
| [KeToanController.cs](../PROJECTBASE/BE/Controllers/KETOAN/KeToanController.cs) | TscdList, TscdSave, TscdDelete, TscdSync, TaiKhoanList, ButToanList, ButToanSave, ButToanDelete, SoCai, GiaThanh, BaoCao, KhauHaoGhiSo, KetChuyen, PhanBoDoanhThu, GhiSoHoaDon, QuanTri, NhomDtList, NhomDtLuu, NhomDtXoa |
| [KeToanTienIchController.cs](../PROJECTBASE/BE/Controllers/KETOAN/KeToanTienIchController.cs) | DinhKemList, DinhKemDem, DinhKemLuu, DinhKemTai, DinhKemXoa, DinhKemDaXoa, DinhKemPhucHoi, TaiKhoanLuu, TaiKhoanXoa, NhapExcel, DocTep |
| [ThuTruocController.cs](../PROJECTBASE/BE/Controllers/KETOAN/ThuTruocController.cs) | DuLieu, GanPhieuThu, CanTru, Xoa, TaiKhoanNhan |
| [QTXLPTC_ThanhPhanThamGiaController.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QTXLPTC_ThanhPhanThamGiaController.cs) | GetList, Insert, Update, DeleteList |
| [QuanLyChiController.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyChiController.cs) | BaoCaoLoiNhuan, BaoCaoThongMinh, SucKhoe, PhuongAn, SoTheoDoi, SoKeToan, KhachHang, NganSachDuAn, GetCanhBaoTheoDoi, GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, Duyet, GuiThongTin, GetListBieuMau, InsertBieuMau, UpdateBieuMau, DeleteListBieuMau, GetAllComboboxNguonChi |
| [QuanLyThuController.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.cs) | GetList, GetById, GetByPost, GetThongKeThuDuAn, Insert, Update, Delete, DeleteList, Duyet, BoDuyet, GuiDuyet, TimHopDong, SoDuTaiKhoan, GuiThongTin, GetListBieuMau, InsertBieuMau, UpdateBieuMau, DeleteListBieuMau |
| [QuyTrinhXuLyPhieuTaiChinhController.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuyTrinhXuLyPhieuTaiChinhController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllForComboboxLoaiPhieuTaiChinh, GetAllForComboboxVaiTro |
| [QuanLyDeNghiThanhToanController.DuyetPhieu.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyDeNghiThanhToanController.DuyetPhieu.cs) | TcDuyetDoc, TcTuChoi, TcDaChi, TcDuyetNhanh |
| [QuanLyTamUngController.DuyetPhieu.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyTamUngController.DuyetPhieu.cs) | TcDuyetDoc, TcTuChoi, TcDaChi, TcDuyetNhanh |
| [QuanLyTamUngController.TamUngDong.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyTamUngController.TamUngDong.cs) | TuDongDoc, TuDongGhi |
| [QuanLyTamUngController.ThuHoi.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyTamUngController.ThuHoi.cs) | ThuHoi, ThuHoiTep |
| [QuanLyThanhToanTamUngController.DuyetPhieu.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyThanhToanTamUngController.DuyetPhieu.cs) | TcDuyetDoc, TcTuChoi, TcDaChi, TcDuyetNhanh |
| [QuanLyThanhToanTamUngController.TamUngDong.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyThanhToanTamUngController.TamUngDong.cs) | TtDongDoc, TtDongGhi |
| [QuanLyChiController.SoQuy.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyChiController.SoQuy.cs) | SoQuyDoc |
| [QuanLyChiController.TongQuanChi.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyChiController.TongQuanChi.cs) | TcChiDoc, TcChiKhDoc, TcChiKhGhi |
| [QuanLyThuController.NganQuy.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.NganQuy.cs) | NganQuy |
| [QuanLyThuController.SoQuy.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.SoQuy.cs) | SoQuyDoc |
| [QuanLyThuController.TheoDoiThu.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.TheoDoiThu.cs) | TheoDoiThuDoc, TheoDoiThuGhi, TheoDoiThuXoa |
| [QuanLyThuController.TongQuanThu.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.TongQuanThu.cs) | TcThuDoc, TcThuGhi, TcThuDuyet |
| [QuanLyThuController.TongThu.cs](../PROJECTBASE/BE/Controllers/TAICHINH/QuanLyThuController.TongThu.cs) | TongThuDoc |

## P08 · 11 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [HopDongPhuLucController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/HopDongPhuLucController.cs) | DanhSach, HopDongNhanSu, ChiTiet, Luu, Xoa |
| [KhenThuongKyLuatController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/KhenThuongKyLuatController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetListByNhanSuId, GetListNhanSuForKhenThuongKyLuat |
| [QuyetDinhDaoTaoBoiDuongController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/QuyetDinhDaoTaoBoiDuongController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetListLopDaoTao, GetListNhanSu |
| [QuyetDinhNhanSuController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/QuyetDinhNhanSuController.cs) | DanhSach, ChiTiet, Luu, Xoa, DinhKemList, DinhKemLuu, DinhKemTai, DinhKemXoa, DinhKemDaXoa, DinhKemPhucHoi |
| [ThongTinNhanSuController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.cs) | GetList, GetById, GetByPost, Insert, Update, UpdateProfile, Delete, DeleteList, GetAllForCombobox, GetAllByPhongBanId, TaoNhanhTaiKhoan, DowloadTemplateExcel, ImportDataExcel, GetListPayroll, Calculate, CalculateAll, GetPayrollMonthModelById, GetListChiLuong, ChiLuong, KeToanLuong, LapPhieuLuong, TongQuanNhanSu, DanhGiaHieuSuat, VinhDanh, PayrollApprove, GetListConfig, GetConfigById, SaveConfig, DeleteConfig, GetFactors, SaveFactor, DeleteFactor, KhoiTao, NangBacDinhKy, CapNhat, NangBacDinhKyAll, BacLuongById, SaveBacLuong, DeleteBacLuong, GetListBacLuong, GetDefaultBacLuongByChucVu, NgachLuongById, SaveNgachLuong, DeleteNgachLuong, GetListNgachLuong, GetListNgachLuongCombobox, GetListBacLuongByNgachAndChucVu, GetListAllowance, GetAllowanceById, GetAllowanceByPost, SaveAllowance, DeleteAllowance, DeleteAllowanceList, GetAllowanceRates, SaveAllowanceRate, DeleteAllowanceRate, GetAllowanceCombobox, GetListPCComTrua, GetPCComTruaById, SavePCComTrua, DeletePCComTrua, GetListPCDocHai, GetPCDocHaiById, SavePCDocHai, DeletePCDocHai, GetPhuCapCombobox, GetListInsuranceConfig, GetInsuranceConfigById, SaveInsuranceConfig, DeleteInsuranceConfig, GetQuaTrinhLuongByNhanSuId, GetQTLuongById, GetDefault, GetListSalaryGradeHistory, GetSalaryGradeHistoryById, SaveSalaryGradeHistory, DeleteSalaryGradeHistory, GetSalaryGradeTimeline, GetSalaryGradeDashboardSummary, GetSalaryGradeAISuggestions, ApproveSalaryGrade, GetListMucLuongCoSo, GetMucLuongCoSoById, SaveMucLuongCoSo, DeleteMucLuongCoSo, GetListThangCong, GetDetailThangCong, GenerateThangCong, LockThangCong, GetChinhSachNgayCongCombobox, GetListNgayNghiLe, SaveNgayNghiLe, DeleteNgayNghiLe, GetNgayNghiLeById, GetListNhanSuNgayLamViec, GetNhanSuNgayLamViecById, GenerateNhanSuNgayLamViec, UpdateNhanSuNgayLamViec, ChotCongNhanSuNgayLamViec, MoKhoaNhanSuNgayLamViec, GetListLuongKhoan, TinhLuongKhoanThang, GetListKhoanNgayNghiTangThem, GetKhoanNgayNghiTangThemById, SaveKhoanNgayNghiTangThem, SaveLuongKhoan, DeleteKhoanNgayNghiTangThem, GetAllForComboboxLuongKhoan, GetPayrollMonthlyTracking, GetBaoHiemTrichNop, GetListChiTamUng, GenerateChiTamUng, SaveChiTamUng, GetChiTamUngById, DeleteChiTamUng, ThongKeSoGioCongNhanVien, GetListTangCa, CalculateTangCa, ApproveTangCa, DeleteTangCa, GetListCauHinhLuongNhanSu, UpdateCauHinhLuongNhanSu, GetPersonalDashboard, GetPersonalDashboardChart, GetSalaryScaleSheet, SaveSalaryScaleVTVL, DeleteSalaryScaleVTVL, GetSalaryScaleVTVLById, GetReportQTTL, GetByIdQTTL, SaveQTTL, DeleteQTTL, GetNhanSuLuongInfo, GetDataTinhTrangHonNhanForCombobox, GetDataChucDanhForCombobox, GetDataQuanLyNhaNuocForCombobox, GetDataTrinhDoChuyenMonForCombobox |
| [ViTriViecLamController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ViTriViecLamController.cs) | GetTree, GetNhanSu, GetHopDong, GetDuAn, PhanCong |
| [ThongTinNhanSuController.DonViLamViec.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.DonViLamViec.cs) | NsdvTim, NsdvDeNghi, NsdvHuy, NsdvDs, NsdvChoDuyet, NsdvLs, NsdvDong, NsdvMoLai, NsdvDuyet, NsdvLuong, NsdvSua, NsdvDvPhu, NsdvTuChoi |
| [ThongTinNhanSuController.HoSoCuaToi.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.HoSoCuaToi.cs) | HscnDoc, HscnLuu, HscnLichSu, HscnPhucHoi, HscnLuong, HscnHuy, NsnTuSuaDs, NsnTuSuaDuyet, NsnTuSuaTuChoi |
| [ThongTinNhanSuController.QuanLyNhanh.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.QuanLyNhanh.cs) | NsnDanhMuc, NsnDanhSach, NsnHoSoLuong, NsnDoc, NsnLuu, NsnLichSu, NsnPhucHoi, NsnKiemTra, NsnKhoi, NsnDuAnGan, NsnDuAnBo, NsnDuAn, NsnCanhBao, NsnChuyenLo, NsnChuyenPhong, NsnChuyenNhom, NsnChuyenNhomDs, NsnChuyenNhomHoanTac, NsnLsDc, Nsn360, NsnDaNhanLuc, NsnDaTim, NsnDaVao, NsnDaRa, NsnDaLo, NsnDaHoanTac, NsnBienDong, NsnLuiNgay, NsnLuiNgayDs, NsnLuiNgayHoanTac, NsnDongDot, NsnDongDotDs, NsnDongDotHoanTac, NsnDaGanChiTra, NsnXuat, NsnNhap, NsnNhapDs, NsnNhapHoanTac, NsnThemDot, NsnThemDotDs, NsnThemDotHoanTac, NsnTgDoc, NsnTgLuu, NsnTgDs, NsnTgTraLai, NsnTgThem, NsnThoiVu |
| [ThongTinNhanSuController.ToChuc.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.ToChuc.cs) | ToChucDoc, ToChucLuu, ToChucSinhNhat, ToChucNhacNgay, ToChucThieuGio, ToChucLichSu |
| [ViTriViecLamController.BoCuc.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ViTriViecLamController.BoCuc.cs) | BoCucCuaToi, BoCucDoc, BoCucGhi |

## P09 · 7 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [BaoCaoCongTacController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/BaoCaoCongTacController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList |
| [DangKyLichCongTac_ThanhPhanController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DangKyLichCongTac_ThanhPhanController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [DangKyLichCongTacController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DangKyLichCongTacController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList |
| [LamViecTaiNhaController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/LamViecTaiNhaController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GuiDuyet, UpdateTrangThaiDuyetForList, UpdateTrangThaiDuyetForAll, ExportWord |
| [NghiPhepController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/NghiPhepController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GuiDuyet, UpdateTrangThaiDuyetForList, UpdateTrangThaiDuyetForAll, ExportWord |
| [PhepTonController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/PhepTonController.cs) | DanhSach, LoaiPhep, Luu, KetChuyen |
| [DangKyLichCongTac_ThanhPhanController.DuTru.cs](../PROJECTBASE/BE/Controllers/DANHMUC/DangKyLichCongTac_ThanhPhanController.DuTru.cs) | DuTruDoc, DuTruGhi |

## P10 · 4 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [LienThongMayChamCongController.cs](../PROJECTBASE/BE/Controllers/LIENTHONG/LienThongMayChamCongController.cs) | CheckInGet, CheckIn, CheckInLo, GetListCongViec, XacNhanCongViecForAll |
| [CHAMCONGController.cs](../PROJECTBASE/BE/Controllers/NHOMQUANLYNHANSU/CHAMCONGController.cs) | GetListPaging, GetListPaging_QuanLyChamCong, GetListPaging_QuanLyChamCong_LichSu, GetListChamCongTaiKhoan, GetById, GetByPost, Insert, Update, Delete, ChamCongTaiHienTruong, ChamCongTaiHienTruong_GetById, ThongKeKetQuaChamCongCaNhanTheoThang |
| [DuLieuChamCongController.cs](../PROJECTBASE/BE/Controllers/NHOMQUANLYNHANSU/DuLieuChamCongController.cs) | GetListPaging, GetListPaging_LichSu |
| [KetQuaChamCongController.cs](../PROJECTBASE/BE/Controllers/NHOMQUANLYNHANSU/KETQUACHAMCONG/KetQuaChamCongController.cs) | GetListPaging, GetById, GetAllForCombobox |

## P11 · 14 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [BangLuongTongHopController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/BangLuongTongHopController.cs) | Export |
| [ChiLuongController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ChiLuongController.cs) | DanhSach, NhanSu, Nhap, Gan, XoaLo, Khoa, CanhBao, ApDung |
| [DiemThangController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/DiemThangController.cs) | CuaToi, DanhSach, Tinh, Chot, Cham, ChamDs, ChamXoa, KhieuNai, ThangDiem, ThangDiemLuu, ThuongNam, DieuChinh, SoSanh, TongCongTy, LyDoTru, QuyChe, QuyThuongToi, QuyThuongNhanVien, VinhDanh, HieuSuat, TyLeLuu |
| [GiaiDoan3Controller.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/GiaiDoan3Controller.cs) | A1, A2, A3, A4, B1, B2, B3, C1, C2, C3, C4, D1, D2, E1, E2, E3, E5, E4, E6, C5 |
| [PCComTruaController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/PCComTruaController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList |
| [PCKhacController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/PCKhacController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList |
| [PCXangXeController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/PCXangXeController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList |
| [PhieuInLuongController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/PhieuInLuongController.cs) | GetPhieuInLuong, Export |
| [ThueTncnController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThueTncnController.cs) | Goi |
| [ThuNhapMoRongController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThuNhapMoRongController.cs) | Goi |
| [ThuongCauHinhController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThuongCauHinhController.cs) | ThamSo, CongThuc, Kiem, GiaLap, Chot, GiuLai, GiaLapDuAn |
| [DiemThangController.HieuSuatAi.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/DiemThangController.HieuSuatAi.cs) | HieuSuatAi |
| [DiemThangController.HieuSuatXuat.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/DiemThangController.HieuSuatXuat.cs) | HieuSuatXuat |
| [DiemThangController.QlccDeuDan.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/DiemThangController.QlccDeuDan.cs) | QlccDeuDan, QlccDeuDanAi |

## P12 · 25 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [BangCongController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/BangCongController.cs) | GetList, GetListNhanSuByNoiLamViecId_Combobox |
| [BangLuongChinhLyController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/BangLuongChinhLyController.cs) | GetList, Export, GiaoDich_Export, ExportTongHop, ChotBangLuong, MoKhoaBangLuong |
| [ChamCongNhanSuDuAnController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.cs) | Apply, GetList, GetListNew, GetByPost, InsertOrUpdate, DeleteList, DeleteList_ChamCong, BangChamCongExport, GetListDuAnByNhanSuChinhLyId_Combobox, GetListNoiLamViecByDuAnId_Combobox |
| [ChamCongNhanVienController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.cs) | GetListPaging, DeleteList, DownloadTemplate, Import |
| [LuongDieuChinhController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/LuongDieuChinhController.cs) | Save, Restore, GetList, Import |
| [NhanSuDuAnController.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/NhanSuDuAnController.cs) | NhanSuDuAnGetList, NhanSuDuAnCongViecGetList, GetCongViecByNhanSu, GetNoiLamViecByNhanSu, InsertOrUpdate |
| [ChamCongNhanSuDuAnController.KhoangNgay.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.KhoangNgay.cs) | KhoangNgay |
| [ChamCongNhanSuDuAnController.LichSuO.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.LichSuO.cs) | LichSuO |
| [ChamCongNhanSuDuAnController.LienThong.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.LienThong.cs) | LienThongSanLuong |
| [ChamCongNhanSuDuAnController.PhamVi.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.PhamVi.cs) | Thành phần dùng chung, xem nội dung lớp |
| [ChamCongNhanSuDuAnController.QuyMo.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.QuyMo.cs) | QuyMoXem |
| [ChamCongNhanSuDuAnController.SanLuongMoi.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanSuDuAnController.SanLuongMoi.cs) | SanLuongMoi |
| [ChamCongNhanVienController.AnhLd.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.AnhLd.cs) | AnhLd |
| [ChamCongNhanVienController.Bm12.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.Bm12.cs) | Bm12DuAn, Bm12Ds, Bm12Mo, Bm12Ls, Bm12NhanLuc, Bm12ChiTra, Bm12KeThua, Bm12Tao, Bm12Luu, Bm12GhiCc, Bm12PhucHoi, Bm12Khoa |
| [ChamCongNhanVienController.ChamNhanh.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.ChamNhanh.cs) | ChamNhanh, ChamNhanhCong |
| [ChamCongNhanVienController.ChamThay.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.ChamThay.cs) | ChamThay, ChamThayCong |
| [ChamCongNhanVienController.DangKyOT.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.DangKyOT.cs) | DangKyOT |
| [ChamCongNhanVienController.LaoDong.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.LaoDong.cs) | LaoDong, LaoDongCong |
| [ChamCongNhanVienController.NghiLam.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.NghiLam.cs) | NghiLam |
| [ChamCongNhanVienController.SanLuongNhanh.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.SanLuongNhanh.cs) | SanLuongNhanh |
| [ChamCongNhanVienController.SanLuongThuNhap.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.SanLuongThuNhap.cs) | SanLuongThuNhap |
| [ChamCongNhanVienController.TbThamQuyen.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/ChamCongNhanVienController.TbThamQuyen.cs) | TbThamQuyen |
| [NhanSuDuAnController.NhanLuc.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/NhanSuDuAnController.NhanLuc.cs) | NhanLucXem, NhanLucGhi, NhanLucBo |
| [NhanSuDuAnController.PhanBo.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/NhanSuDuAnController.PhanBo.cs) | PhanBoXem, PhanBoGhi |
| [NhanSuDuAnController.PhanViecNhom.cs](../PROJECTBASE/BE/Controllers/QUANLYNHANSUCHINHLY/NhanSuDuAnController.PhanViecNhom.cs) | PhanViecNhomXem, PhanViecNhomGhi |

## P13 · 4 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [BanHangController.cs](../PROJECTBASE/BE/Controllers/QUANLYBANHANG/BanHangController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList |
| [PhieuNhapController.cs](../PROJECTBASE/BE/Controllers/QUANLYBANHANG/PhieuNhapController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, Get_GiaVon |
| [XuatNhapTonKhoController.cs](../PROJECTBASE/BE/Controllers/QUANLYBANHANG/XuatNhapTonKhoController.cs) | Export |
| [ThongKeLoiNhuanBanHang.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeLoiNhuanBanHang.cs) | ExportExcel_BaoCaoTongHopCongViec |

## P14 · 8 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [QuanLyXeController.cs](../PROJECTBASE/BE/Controllers/DANHMUC/QuanLyXeController.cs) | GetList, GetById, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox |
| [BaoTriTaiSanController.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/BaoTriTaiSanController.cs) | TongQuan, TaiSan, KeHoach, KeHoachLuu, KeHoachXoa, Phieu, PhieuLuu, PhieuChuyen, PhieuXoa, TaoPhieu |
| [TaiSanCanXuLyController.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/TaiSanCanXuLyController.cs) | GetList, GetById, GetByPost, Insert, Update, DeleteList, GetAllLoaiXuLyForCombobox |
| [TaiSanDangQuanLyController.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/TaiSanDangQuanLyController.cs) | GetList, GetById, XacNhanTaiSan, ChuyenGiaoTaiSan, GetAllForCombobox, ViTri, LichSuViTri, LuuViTri |
| [ThongTinTaiSanController.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/ThongTinTaiSanController.cs) | GetList, GetById, GiaTri, VongDoi, GetByPost, Insert, Update, Delete, DeleteList, GetAllForCombobox, UpdateAllBarcode, ChuyenGiaoTaiSan, GetListChuyenGiao, UpdateChuyenGiao, ViTri, LichSuViTri, LuuViTri, NhacViTri |
| [ThongTinTaiSanController.GiaoNhan.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/ThongTinTaiSanController.GiaoNhan.cs) | GiaoNhanDoc, GiaoNhanGhi, GiaoNhanXoa |
| [ThongTinTaiSanController.LuanChuyen.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/ThongTinTaiSanController.LuanChuyen.cs) | TsAnh, TsScanCongKhai |
| [ThongTinTaiSanController.QuanLy.cs](../PROJECTBASE/BE/Controllers/QUANLYTAISAN/ThongTinTaiSanController.QuanLy.cs) | QuanLyDoc, QuanLyToi |

## P15 · 17 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [ThongKeKetQuaCongViecController.cs](../PROJECTBASE/BE/Controllers/DUAN/ThongKeKetQuaCongViecController.cs) | ThongKeKetQuaCongViec, ThongKeKetQuaCongViecP, ThongKeKetQuaCongViecTuan, ThongKeKetQuaCongViecTuanP |
| [ThongKeKetQuaCongViecDuAnController.cs](../PROJECTBASE/BE/Controllers/DUAN/THONGKEKETQUACONGVIECDUAN/ThongKeKetQuaCongViecDuAnController.cs) | ThongKeKetQuaCongViecDuan |
| [EmailController.cs](../PROJECTBASE/BE/Controllers/HETHONG/EmailController.cs) | GetEmailConfig, GetCaiDatEmail, Update, GuiMail_LayLaiMatKhau |
| [HoatDongController.cs](../PROJECTBASE/BE/Controllers/HETHONG/HoatDongController.cs) | DanhSach, CuaToi, Luu, Xong, Huy, Xoa, NguoiDung |
| [ThongBaoController.cs](../PROJECTBASE/BE/Controllers/HETHONG/ThongBaoController.cs) | GetListPaging, GetById, GetByPost, Insert, Update, DeleteList, GetAllForCombobox, GetSoLuongThongBao, CanhBaoViec, NgayLe, TongKetViec, Chat, GhiChu, LuuGhiChu, XoaGhiChu, HenGhiChu, ThuGhiChu, GmailCuaToi, LichLamViec, KetNoiLich, ChiaSeLich, LuuChiaSeLich, DriveCuaToi, LuuDrive, NhacCuaToi, BangTin, DoiTuongNhan, GuiTinNhan, CanXem, TruyCap, NhacLichSu, GuiNhac, XuLyNhac, NhacTaiChinh |
| [BangChamCongTheoGioController.cs](../PROJECTBASE/BE/Controllers/THONGKE/BangChamCongTheoGioController.cs) | DuLieu, ExportData |
| [BaoCaoNhanSuCongViecController.cs](../PROJECTBASE/BE/Controllers/THONGKE/BaoCaoNhanSuCongViecController.cs) | ExportData |
| [HomeController.cs](../PROJECTBASE/BE/Controllers/THONGKE/HomeController.cs) | GetKPI, GetLichCongTac, GetChiTietNhanSu, GetThongBao, GetBugChart, GetListTrangThaiNhanVien, GetLichSoGioCongNhanVienTuyChinh, GetKpiTongQuanAsync, GetThuChiTheoThangAsync, GetCoCauChiPhiAsync, GetPhuongThucThanhToanAsync, GetPortfolioDuAnAsync, GetPhieuChoDuyetAsync, GetNhanSuTaiChinhAsync, GetCanhBaoAsync, GetDuAnLookupAsync, GetGiaiDoanLookupAsync, GetTaiKhoanLookupAsync |
| [SoGioCongNhanVienSoVoiDuAnController.cs](../PROJECTBASE/BE/Controllers/THONGKE/SoGioCongNhanVienSoVoiDuAnController.cs) | DuLieu, ExportExcel |
| [ThongKeBaoCaoCongViecCaNhanController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeBaoCaoCongViecCaNhanController.cs) | ThongKeCongViecCaNhan, ThongKeXuLy, ThongKeCongViecCaNhanNew, ThongKeBaoCaoCongViecCapDuoi, GetPhieuLuongCaNhan, ExportPhieuLuongCaNhan |
| [ThongKeCongViecOTController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeCongViecOTController.cs) | GetList, Export |
| [ThongKeController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeController.cs) | ExportExcel_BaoCaoTongHopCongViec |
| [ThongKeQuanLyChiController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeQuanLyChiController.cs) | GetDataExport |
| [ThongKeSoGioCongController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeSoGioCongController.cs) | ExportExcel_ThongKeSoGioCongNhanVien, DuLieu, LoaiTru, GetThongKeGioCongPhongBan, GetHeaderCaNhan, GetCanhBaoDuyet |
| [ThongKeSoGioCongTheoDuAnController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeSoGioCongTheoDuAnController.cs) | TheoDoiGioCongHopDong, TheoDoiGioCongHopDong_Viec, ExportExcel_ThongKeSoGioCongTheoDuAn |
| [ThongKeViecController.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeViecController.cs) | ThongKeSoGioCongNhanVienSoVoiCongTy, ThongKeSoGioOTCaNhan, ThongKeSoGioCongPhongBanSoVoiCongTy, ThongKeSoGioCongDuAnSoVoiCongTy, ThongKeSoDuAnQuaHanSoVoiCongTy, ThongKeSoGioCongQuaHanSoVoiCongTy, ThongKeSoGioCongQuaHanSoVoiPhongBan, ThongKeCaNhanQuaHan2ThangLienTiep, ThongKeNhanVienCoSoGioVuotMucChuan |
| [ThongKeBaoCaoCongViecCaNhanController.BaoCaoMau.cs](../PROJECTBASE/BE/Controllers/THONGKE/ThongKeBaoCaoCongViecCaNhanController.BaoCaoMau.cs) | BaoCaoMau, DsNguoiChon, ViecTheoDuAn, BanLamViecTongHop, BanLamViecDashboard, TheoHan, ChiTietNhomViec, DienBienViec, DuAnCuaToi |

## P16 · 5 tệp

| Tệp | Tên phương thức công khai để tra cứu |
|---|---|
| [TuDongHoaController.cs](../PROJECTBASE/BE/Controllers/DUAN/TuDongHoaController.cs) | DanhSach, Luu, NhatKy, ChayNgay |
| [CuocHopController.cs](../PROJECTBASE/BE/Controllers/HETHONG/CuocHopController.cs) | DanhSach, ChiTiet, Luu, Xoa, ViecLuu, ViecXoa, TaoCongViec, DatPhong |
| [DeXuatController.cs](../PROJECTBASE/BE/Controllers/HETHONG/DeXuatController.cs) | DanhSach, Dem, ChiTiet, Luu, Duyet, RutLai, Xoa |
| [KhoTaiLieuController.cs](../PROJECTBASE/BE/Controllers/HETHONG/KhoTaiLieuController.cs) | Cay, Tep, ThuMucLuu, ThuMucXoa, TaiLen, TaiVe, PhienBan, TepXoa |
| [PhongHopController.cs](../PROJECTBASE/BE/Controllers/HETHONG/PhongHopController.cs) | Phong, PhongLuu, Lich, Dat, Huy |

## Nguồn liên quan đến quản lý công việc và duyệt việc

Các mục dưới đây bổ sung tham chiếu chéo cho nhóm P04. Các tệp giao diện và dịch vụ không được tính vào số controller BE ở trên.

| Mã | Màn hình và nguồn | Xử lý cần đối chiếu |
| --- | --- | --- |
| [P17](P17.md) | [Quản lý công việc](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/Index.cshtml), [Phân việc](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/PhanViec.cshtml), [Chi tiết](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/PopupDetail.cshtml) | Phạm vi, phân công, quyền sửa, xác nhận ban đầu. |
| [P18](P18.md) | [Chờ tôi duyệt](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js), [điều khiển duyệt](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.ViTriDuyet.cs), [dịch vụ](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs) | Trong Index.cshtml dòng 343 mở tab, dòng 369–385 làm mới số chờ. Tệp JavaScript dòng 419 trở đi lấy bốn danh sách và xử lý kết quả theo từng nhóm. |
| [P19](P19.md) | [Biểu mẫu](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L865), [lệnh lưu](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73777), [trình duyệt](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76567), [hoàn thành trực tiếp](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L8772) | Đọc riêng kết quả lưu, XlGhiGio và XlTrinhDuyet. Nếu gọi HoanThanhViecChinh, đối chiếu hai lần xét quyền và trạng thái sau tải lại. |
| [P20](P20.md) | [Duyệt việc con](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecCon.cshtml), [nút từ SQL](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L839), [cửa sổ lỗi](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L277), [dịch vụ lỗi](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2938) | So bộ lọc theo phiên bản, tên hàm duyệt và xóa, lệnh thực gửi, cờ trên dòng và tổng giờ. |
