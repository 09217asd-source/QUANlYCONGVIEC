using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Globalization;
using System.Net.Http;
using System.Text.RegularExpressions;

namespace FE.Controllers.DUAN
{
    // Phase 22 (30/11/2026): vị trí chọn nhanh (Công ty / Hiện trường / Nhà / Hiện tại) + người duyệt hoàn thành công việc chính.
    // Dùng chung GctdProxy (QuanLyCongViecController.GioCongTuDong.cs) — trả JSON thô {IsSuccess, Data}.
    public partial class QuanLyCongViecController
    {
        private static decimal? So(string? v) => decimal.TryParse((v ?? "").Replace(',', '.'), NumberStyles.Float, CultureInfo.InvariantCulture, out var d) ? d : null;

        // ===== 01/12/2026: xác định vị trí bằng link Google Maps (kể cả link rút gọn maps.app.goo.gl khi bấm "Chia sẻ") =====
        // Chỉ đi theo các tên miền Google Maps ở MỌI bước chuyển hướng (tránh dùng máy chủ để gọi trang khác), tối đa 6 bước, 8 giây.
        private static readonly HttpClient _ggMaps = new(new HttpClientHandler { AllowAutoRedirect = false }) { Timeout = TimeSpan.FromSeconds(8) };
        private static bool LaGoogleMaps(Uri u) =>
            u.Scheme is "https" or "http" && (u.Host is "maps.app.goo.gl" or "goo.gl" or "g.co" or "google.com" or "google.com.vn" or "maps.google.com"
                || u.Host.EndsWith(".google.com", StringComparison.OrdinalIgnoreCase) || u.Host.EndsWith(".google.com.vn", StringComparison.OrdinalIgnoreCase));
        private static (decimal lat, decimal lon)? DocToaDo(string s)
        {
            s = Uri.UnescapeDataString(s ?? "");
            foreach (var mau in new[] { @"!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)", @"@(-?\d+\.\d+),\s*(-?\d+\.\d+)", @"[?&](?:q|query|ll|destination|center|markers)=(-?\d+\.\d+),\s*\+?(-?\d+\.\d+)",
                                         @"/(?:search|place|dir)/(-?\d+\.\d+),\s*\+?(-?\d+\.\d+)", @"\[null,null,(-?\d+\.\d+),(-?\d+\.\d+)\]" })
            {
                var m = Regex.Match(s, mau);
                if (m.Success && So(m.Groups[1].Value) is decimal a && So(m.Groups[2].Value) is decimal b && Math.Abs(a) <= 90 && Math.Abs(b) <= 180 && !(a == 0 && b == 0)) return (a, b);
            }
            return null;
        }
        [HttpGet]
        public async System.Threading.Tasks.Task<IActionResult> MoLinkBanDo(string url)
        {
            try
            {
                if (!Uri.TryCreate((url ?? "").Trim(), UriKind.Absolute, out var u) || !LaGoogleMaps(u)) return Json(new { IsSuccess = false, Message = "Chỉ nhận link Google Maps (maps.app.goo.gl, google.com/maps…)." });
                if (DocToaDo(u.ToString()) is (decimal la, decimal lo)) return Json(new { IsSuccess = true, Data = new { Url = u.ToString(), Lat = la, Lon = lo } });
                for (var i = 0; i < 6; i++)
                {
                    using var res = await _ggMaps.GetAsync(u, HttpCompletionOption.ResponseHeadersRead);
                    var toi = res.Headers.Location;
                    if ((int)res.StatusCode is >= 300 and < 400 && toi != null)
                    {
                        u = toi.IsAbsoluteUri ? toi : new Uri(u, toi);
                        if (!LaGoogleMaps(u)) return Json(new { IsSuccess = false, Message = "Link chuyển tới trang không phải Google Maps." });
                        if (DocToaDo(u.ToString()) is (decimal a1, decimal b1)) return Json(new { IsSuccess = true, Data = new { Url = u.ToString(), Lat = a1, Lon = b1 } });
                        continue;
                    }
                    // Trang cuối: tìm toạ độ trong nội dung (đọc tối đa 600 KB)
                    using var st = await res.Content.ReadAsStreamAsync(); var buf = new char[600_000];
                    using var rd = new System.IO.StreamReader(st); var n = await rd.ReadBlockAsync(buf, 0, buf.Length);
                    if (DocToaDo(new string(buf, 0, n)) is (decimal a2, decimal b2)) return Json(new { IsSuccess = true, Data = new { Url = u.ToString(), Lat = a2, Lon = b2 } });
                    break;
                }
                return Json(new { IsSuccess = false, Message = "Link không chứa toạ độ. Trên Google Maps hãy bấm giữ (hoặc chuột phải) vào điểm cần lấy rồi chia sẻ / copy toạ độ." });
            }
            catch (Exception) { return Json(new { IsSuccess = false, Message = "Không mở được link Google Maps lúc này, hãy thử lại hoặc dán toạ độ \"vĩ độ, kinh độ\"." }); }
        }

        // 01/12/2026: Xử lý công việc ("Việc của tôi") — xem nhanh + dời hạn / đổi người / ghi giờ (máy chủ kiểm quyền trong sp_QCV_XL_*)
        [HttpGet] public IActionResult XlChiTiet(Guid congViecId) => GctdProxy(URL_API.QCV_XL_CHITIET, new { CongViecId = congViecId });
        [HttpPost] public IActionResult XlCapNhat(Guid congViecId, DateTime? denNgay, Guid? nguoiThucHienId, Guid? assignTo, bool boAssign = false, DateTime? tuNgay = null)
            => GctdProxy(URL_API.QCV_XL_CAPNHAT, new { CongViecId = congViecId, TuNgay = tuNgay, DenNgay = denNgay, NguoiThucHienId = nguoiThucHienId, AssignTo = assignTo, BoAssign = boAssign });   // 01/12/2026: tuNgay — kéo thả trên Lịch
        // 02/12/2026: xử lý trên danh sách Phân việc — thêm chi tiết / trình duyệt hoàn thành (sp_QCV_XL_ThemChiTiet / sp_QCV_XL_TrinhDuyet, chỉ AssignTo)
        [HttpPost] public IActionResult XlThemChiTiet(Guid congViecId, string? ten, string? soGio, DateTime? ngay, bool xong = false, string? weight = null, int? priority = null, bool dung = false, bool isOT = false, string? lyDoOT = null, string? lat = null, string? lon = null)
            => GctdProxy(URL_API.QCV_XL_THEMCHITIET, new { CongViecId = congViecId, NoiDung = ten, SoGio = (double?)So(soGio), Ngay = ngay, Xong = xong, Weight = (double?)So(weight), Priority = priority, Dung = dung, IsOT = isOT, LyDoOT = lyDoOT, Lat = So(lat), Lon = So(lon) });
        [HttpPost] public IActionResult XlTrinhDuyet(Guid congViecId, string? ketQua)
            => GctdProxy(URL_API.QCV_XL_TRINHDUYET, new { CongViecId = congViecId, NoiDung = ketQua });
        [HttpPost] public IActionResult XlDoiTrangThai(Guid congViecId, int trangThaiId)
            => GctdProxy(URL_API.QCV_XL_DOITRANGTHAI, new { CongViecId = congViecId, TrangThaiId = trangThaiId });
        [HttpPost] public IActionResult XlXoaChiTiet(Guid chiTietId)
            => GctdProxy(URL_API.QCV_XL_XOACHITIET, new { ChiTietId = chiTietId });
        // 15/12/2026: dòng giờ đã xoá trong popup — lenh: ds · phuchoi (ids = Id dòng, phẩy ngăn)
        [HttpPost] public IActionResult ViecConDaXoa(Guid congViecId, string? lenh, string? ids)
            => GctdProxy(URL_API.QCV_VIECCON_DAXOA, new { Lenh = lenh, CongViecId = congViecId, DuLieu = ids });
        [HttpPost] public IActionResult XlKetQua(Guid congViecId, string? ketQua)
            => GctdProxy(URL_API.QCV_XL_KETQUA, new { CongViecId = congViecId, NoiDung = ketQua });
        [HttpPost] public IActionResult XlDinhKem(Guid congViecId, string? thuMuc)
            => GctdProxy(URL_API.QCV_XL_DINHKEM, new { CongViecId = congViecId, NoiDung = thuMuc });
        // 11/12/2026: khối lượng công việc + báo cáo tiến độ / vướng mắc / hoàn thành — lenh: ds · dm · kh · khanang · ct · datkh · datkhmoi · baocao · traloi · xoanhap
        [HttpGet] public IActionResult TongQuanCaNhan(DateTime? thang, string? nguoi) => GctdProxy(URL_API.QCV_TONGQUAN_CANHAN, new { Thang = thang, UserName = nguoi });   // 11/12/2026; 12/12 khuya nguoi = xem nhân viên khác (BE kiểm quyền)
        [HttpGet] public IActionResult TongQuanCaNhanDs(DateTime? thang) => GctdProxy(URL_API.QCV_TONGQUAN_CANHAN_DS, new { Thang = thang });   // 12/12/2026 khuya
        [HttpGet] public IActionResult TongQuanPhong(DateTime? tuNgay, DateTime? denNgay, Guid? duAnId) => GctdProxy(URL_API.QCV_TONGQUAN_PHONG, new { TuNgay = tuNgay, DenNgay = denNgay, DuAnId = duAnId });   // 11/12/2026 hình 1.1.4
        [HttpGet] public IActionResult TongQuanCongTy(DateTime? tuNgay, DateTime? denNgay) => GctdProxy(URL_API.QCV_TONGQUAN_CONGTY, new { TuNgay = tuNgay, DenNgay = denNgay });   // 11/12/2026 hình 1.1.5
        [HttpGet] public IActionResult QldaBaoCaoTk(string? lenh, Guid? duAnId, DateTime? tuNgay, DateTime? denNgay, string? loai, string? trangThai, string? tuKhoa) => GctdProxy(URL_API.QLDA_BAOCAOTK, new { Lenh = lenh, DuAnId = duAnId, TuNgay = tuNgay, DenNgay = denNgay, Loai = loai, TrangThai = trangThai, TuKhoa = tuKhoa });   // 11/12 hình 26–29
        [HttpPost] public IActionResult QldaThongTinThem(string? lenh, Guid duAnId, string? dichVu, Guid? phongBanId) => GctdProxy(URL_API.QLDA_THONGTINTHEM, new { Lenh = lenh, DuAnId = duAnId, DichVu = dichVu, PhongBanId = phongBanId });   // 11/12 hình 21
        [HttpGet] public IActionResult QldaDanhSach(DateTime? tuNgay, DateTime? denNgay, string? tuKhoa, Guid? phongBanId, Guid? nguoiPhuTrachId) => GctdProxy(URL_API.QLDA_DANHSACH, new { TuNgay = tuNgay, DenNgay = denNgay, TuKhoa = tuKhoa, PhongBanId = phongBanId, NguoiPhuTrachId = nguoiPhuTrachId });   // 11/12 hình 20
        [HttpGet] public IActionResult QldaTongQuan(int? nam, Guid? loaiDuAnId, string? trangThai, Guid? phongBanId, string? phamVi) => GctdProxy(URL_API.QLDA_TONGQUAN, new { Nam = nam, LoaiDuAnId = loaiDuAnId, TrangThai = trangThai, PhongBanId = phongBanId, PhamVi = phamVi });   // 11/12 hình 19
        [HttpGet] public IActionResult TongQuanQLDA(DateTime? tuNgay, DateTime? denNgay, Guid? loaiDuAnId, Guid? duAnId, Guid? leaderId) => GctdProxy(URL_API.QCV_TONGQUAN_QLDA, new { TuNgay = tuNgay, DenNgay = denNgay, LoaiDuAnId = loaiDuAnId, DuAnId = duAnId, LeaderId = leaderId });   // 11/12/2026 hình 1.1.3
        [HttpGet] public IActionResult TongQuanDuAn(Guid duAnId, DateTime? tuNgay, DateTime? denNgay) => GctdProxy(URL_API.QCV_TONGQUAN_DUAN, new { DuAnId = duAnId, TuNgay = tuNgay, DenNgay = denNgay });   // 11/12/2026 hình 1.1.2
        [HttpGet] public IActionResult TongQuanDonVi(DateTime? thang, string? phamVi, Guid? ma) => GctdProxy(URL_API.QCV_TONGQUAN_DONVI, new { Thang = thang, PhamVi = phamVi, Ma = ma });   // 11/12/2026 tab «Việc đơn vị»
        [HttpPost] public IActionResult KhoiLuong(string lenh, Guid? congViecId, string? duLieu)
            => GctdProxy(URL_API.QCV_KHOILUONG, new { Lenh = lenh, CongViecId = congViecId, DuLieu = duLieu });
        // 11/12/2026: chốt việc định kỳ — lenh: duan · bang · chot · lichsu
        [HttpPost] public IActionResult ChotKy(string lenh, string? duLieu) => GctdProxy(URL_API.QCV_CHOTKY, new { Lenh = lenh, DuLieu = duLieu });
        // 13/12/2026: «Còn bao nhiêu việc» + «Chép hôm qua» — lenh: toi · nhom · ds · homqua (sp_QCV_ConLai, chỉ đọc)
        [HttpPost] public IActionResult ConLai(string lenh, string? duLieu) => GctdProxy(URL_API.QCV_CONLAI, new { Lenh = lenh, DuLieu = duLieu });
        // 14/12/2026: «Dọn việc tồn» — lenh: ds · xoa · nhac · lo · phuchoi (sp_QCV_DonViec, BE kiểm chức năng quanlycongviec_donvieccontroller)
        [HttpPost] public IActionResult DonViec(string lenh, string? duLieu) => GctdProxy(URL_API.QCV_DONVIEC, new { Lenh = lenh, DuLieu = duLieu });
        [HttpPost] public IActionResult XlGhiGio(Guid congViecId, string? soGio, DateTime? ngay, string? noiDung, bool isOT = false)
            => GctdProxy(URL_API.QCV_XL_GHIGIO, new { CongViecId = congViecId, SoGio = (double?)So(soGio), Ngay = ngay, NoiDung = noiDung, IsOT = isOT });

        // 01/12/2026: Phân việc — số trên các ô lọc nhanh, kế thừa tab + bộ lọc chung (cùng tham số với GetListPhanViec)
        [HttpGet]
        public IActionResult PhanViecDemNhanh(MODELS.DUAN.QUANLYCONGVIEC.Requests.GetListQuanLyCongViecRequest p)
            => GctdProxy(URL_API.QCV_PV_DEMNHANH, new { p.PhongBanId, p.DuAnId, p.GiaiDoanId, p.CongViecTrongGiaiDoanId, TrangThaiId = (int?)p.TrangThaiId, p.TuNgay, p.DenNgay, p.NguoiThucHienId, p.NguoiKiemTraId, p.AssignTo, p.TextSearch, p.ChuaXacDinh, p.Tab, p.TinhThanhId });   // 06/12/2026: + lọc tỉnh

        // 01/12/2026: đặt mức ưu tiên (1 Bình thường, 2 Trung bình, 3 Cao) — máy chủ kiểm quyền
        // 01/12/2026: bản tin việc 8h sáng — đọc (nhan bỏ trống) / bật / tắt của chính mình
        // 03/12/2026: bộ lọc đã lưu dùng chung — dùng cho Phân việc, Xử lý công việc, Danh sách dự án (manHinh); máy chủ kiểm quyền
        [HttpPost] public IActionResult BoLocDs(string manHinh) => GctdProxy(URL_API.QCV_BOLOC_DS, new { ManHinh = manHinh });
        [HttpPost] public IActionResult BoLocLuu(Guid? id, string manHinh, string ten, string? duLieu, int phamVi = 0) => GctdProxy(URL_API.QCV_BOLOC_LUU, new { Id = id, ManHinh = manHinh, Ten = ten, DuLieu = duLieu, PhamVi = phamVi });
        [HttpPost] public IActionResult BoLocXoa(Guid id) => GctdProxy(URL_API.QCV_BOLOC_XOA, new { Id = id });
        [HttpPost] public IActionResult BanTinNhan(bool? nhan) => GctdProxy(URL_API.QCV_BANTIN_NHAN, new { Nhan = nhan });
        [HttpPost] public IActionResult DatUuTien(Guid congViecId, int muc) => GctdProxy(URL_API.QCV_UUTIEN, new { CongViecId = congViecId, Muc = muc });

        // 03/12/2026: Phân việc — tổng số việc từng nhóm (Nhóm theo dự án / người / trạng thái / hạn), cùng tham số với GetListPhanViec
        [HttpGet]
        public IActionResult PhanViecDemNhom(MODELS.DUAN.QUANLYCONGVIEC.Requests.GetListQuanLyCongViecRequest p)
            => GctdProxy(URL_API.QCV_PV_DEMNHOM, new { p.PhongBanId, p.DuAnId, p.GiaiDoanId, p.CongViecTrongGiaiDoanId, TrangThaiId = (int?)p.TrangThaiId, p.TuNgay, p.DenNgay, p.NguoiThucHienId, p.NguoiKiemTraId, p.AssignTo, p.TextSearch, p.ChuaXacDinh, p.Tab, p.TrangThai, p.NhomTheo, p.TinhThanhId });   // 06/12/2026: + lọc tỉnh

        [HttpGet] public IActionResult ViTriGoiY(Guid? duAnId) => GctdProxy(URL_API.QCV_VITRI_GOIY, new { DuAnId = duAnId });

        // Trang Danh mục › Vị trí bản đồ: toạ độ mặc định của công ty/đơn vị, khách hàng, dự án, nhà của tôi
        public IActionResult ViTriBanDo()
        {
            ViewBag.CoQuyenSua = CoQuyenSua();
            return View("~/Views/DuAn/QuanLyCongViec/ViTriBanDo.cshtml");
        }
        [HttpGet] public IActionResult ViTriDanhSach(string? loai, string? tim) => GctdProxy(URL_API.QCV_VITRI_DANHSACH, new { Loai = loai, Tim = tim });
        [HttpPost]
        public IActionResult ViTriLuuMuc(string loai, Guid refId, string? lat, string? lon, string? diaChi, int? banKinhM, bool xoa = false)
        {
            // Khách hàng / dự án: cần quyền sửa Quản lý công việc; công ty: SP chỉ cho CEO/quản trị; nhà: của chính mình
            // 17/12/2026 P1: dự án kiểm ở máy chủ (sp_VITRI_LuuMuc → dbo.fn_VITRI_DuAn_QuyenSua), không còn theo quyền Quản lý công việc
            if (loai == "KHACHHANG" && !CoQuyenSua()) return Json(new { IsSuccess = false, Message = "Bạn không có quyền sửa vị trí khách hàng." });
            return GctdProxy(URL_API.QCV_VITRI_LUUMUC, new { Loai = loai, RefId = refId, Lat = So(lat), Lon = So(lon), DiaChi = diaChi, BanKinhM = banKinhM, Xoa = xoa });
        }
        [HttpPost]
        public IActionResult ViTriLuu(string loai, string? lat, string? lon, string? ten, string? diaChi, int? banKinhM)
            => GctdProxy(URL_API.QCV_VITRI_LUU, new { Loai = loai, Lat = So(lat), Lon = So(lon), Ten = ten, DiaChi = diaChi, BanKinhM = banKinhM });

        [HttpGet] public IActionResult DuyetHtLay(Guid congViecId) => GctdProxy(URL_API.QCV_DUYETHT_LAY, new { CongViecId = congViecId });
        [HttpPost]
        public IActionResult DuyetHtGan(Guid congViecId, Guid? nguoiDuyetId)
        {
            var q = GetPhanQuyen(); if (q == null || !(q.IsThem || q.IsCapNhat)) return Json(new { IsSuccess = false, Message = "Bạn không có quyền đổi người duyệt hoàn thành." });
            return GctdProxy(URL_API.QCV_DUYETHT_GAN, new { CongViecId = congViecId, NguoiDuyetId = nguoiDuyetId });
        }
        [HttpPost]
        public IActionResult DuyetHtGhiGio(Guid congViecId, string? soGio, string? noiDung, string? lat, string? lon)
            => GctdProxy(URL_API.QCV_DUYETHT_GHIGIO, new { CongViecId = congViecId, SoGio = So(soGio) ?? 0m, NoiDung = noiDung, Lat = So(lat), Lon = So(lon) });
        [HttpPost]
        public IActionResult DuyetHtNhanh(Guid congViecId, string? soGio, string? noiDung, string? lat, string? lon, string? ngayHT)
            => GctdProxy(URL_API.QCV_DUYETHT_NHANH, new { CongViecId = congViecId, SoGio = So(soGio), NoiDung = noiDung, Lat = So(lat), Lon = So(lon),
                NgayHoanThanh = DateTime.TryParseExact(ngayHT, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var nht) ? nht : (DateTime?)null });   // 11/12/2026: ngày hoàn thành người duyệt xác nhận
        [HttpPost]
        // 11/12/2026: trưởng phòng / người duyệt điều chỉnh ngày hoàn thành (chỉ ngày; SP kiểm quyền + tháng đã chi lương)
        public IActionResult SuaNgayHT(Guid congViecId, string? ngay, string? lyDo, bool chiKiem = false)
            => GctdProxy(URL_API.QCV_SUA_NGAYHT, new { CongViecId = congViecId, LyDo = lyDo, ChiKiem = chiKiem,
                Ngay = DateTime.TryParseExact(ngay, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d) ? d : (DateTime?)null });
        [HttpPost]
        public IActionResult DuyetHtTraLai(Guid congViecId, string? lyDo)
            => GctdProxy(URL_API.QCV_DUYETHT_TRALAI, new { CongViecId = congViecId, NoiDung = lyDo });
        [HttpGet] public IActionResult DuyetMoiCuaToi() => GctdProxy(URL_API.QCV_DUYET_MOI_CUATOI, new { });
        [HttpPost] public IActionResult DuyetMoi(Guid congViecId) => GctdProxy(URL_API.QCV_DUYET_MOI, new { CongViecId = congViecId });
        [HttpGet] public IActionResult DuyetChiTiet(Guid congViecId) => GctdProxy(URL_API.QCV_DUYET_CHITIET, new { CongViecId = congViecId });
        [HttpGet] public IActionResult DuyetGioCuaToi() => GctdProxy(URL_API.QCV_GIO_CUATOI, new { });
        [HttpPost] public IActionResult DuyetGioNhanh(string ids, byte duyet, string? lyDo) => GctdProxy(URL_API.QCV_GIO_NHANH, new { Ids = ids, Duyet = duyet, NoiDung = lyDo });
        [HttpGet] public IActionResult DuyetTestCuaToi() => GctdProxy(URL_API.QCV_TEST_CUATOI, new { });
        [HttpPost]
        public IActionResult DuyetTestXuLy(Guid loiId, string thaoTac, string? noiDung, string? soGio)
            => GctdProxy(URL_API.QCV_TEST_XULY, new { CongViecId = loiId, ThaoTac = thaoTac, NoiDung = noiDung, SoGio = So(soGio) });
        [HttpGet] public IActionResult DuyetDemCuaToi() => GctdProxy(URL_API.QCV_DEM_CUATOI, new { });
        [HttpPost] public IActionResult BinhLuanThongBao(Guid congViecId, string? dsNhac, string? noiDung)
            => GctdProxy(URL_API.QCV_BINHLUAN_THONGBAO, new { CongViecId = congViecId, Ids = dsNhac, NoiDung = noiDung });
        [HttpGet] public IActionResult DuyetHtCuaToi() => GctdProxy(URL_API.QCV_DUYETHT_CUATOI, new { });
    }
}
