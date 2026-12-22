using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.THONGKE.HOME.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    // ===== PHÂN HỆ NHÂN SỰ — màn của controller khác đặt trong phân hệ (mẫu KeToanController.ManPhanHe / QuanLyDuAnController.ManDuAn) =====
    // View bọc Views/QuanLyNhanSu/ThongTinNhanSu/PhanHe/*.cshtml nạp NGUYÊN view gốc qua _Khung → mọi đọc/ghi vẫn qua action + BE API sẵn có
    // (KHÔNG thêm BE). Ngữ cảnh ?sbph=nhansu → quyền theo phân hệ Nhân sự cho các controller thành viên (Common._phanHe["nhansu"]).
    public partial class ThongTinNhanSuController
    {
        private const string PH_NS = "nhansu", TEN_NS = "Nhân sự", V_NS = "~/Views/QuanLyNhanSu/ThongTinNhanSu/PhanHe/";

        // Dashboard nhân sự (gốc DashboardNhanSuController.Index) — cùng BE API home/get-kpi
        // 07/12/2026 gom dashboard: «Dashboard nhân sự» là tab #dashboard của view chính «Tổng quan nhân sự» → lối cũ của phân hệ mở đúng tab
        // (giữ ?sbph=nhansu / ?sbembed=1). ?sbgoc=1 vẫn vẽ màn bọc cũ.
        [HttpGet]
        public IActionResult TongQuan()
        {
            if (Request.Query["sbgoc"] != "1")
            {
                var qs = Request.QueryString.Value ?? "";
                if (string.IsNullOrEmpty(Request.Query["sbph"])) qs += (qs.Length > 0 ? "&" : "?") + "sbph=" + PH_NS;
                return Redirect("/ThongTinNhanSu/TongQuanNhanSu" + qs);   // 12/12/2026: lối vào «Tổng quan» mở tab đầu (chủ dự án «mặc định chọn tab đầu tiên»)
            }
            var obj = new MODELHome();
            ResponseData r = this.PostAPI(URL_API.HOME_GET_KPI, new { });
            if (r.Status && r.Data != null) obj.KPICards = JsonConvert.DeserializeObject<List<MODELKPICard>>(r.Data.ToString());
            ViewBag.KtGocModel = obj;
            ViewBag.PhanQuyenThongBao = GetPhanQuyen("thongbaocontroller");
            ViewBag.PhanQuyenLichCongTac = GetPhanQuyen("DangKyLichCongTac_thanhPhanController");
            ViewBag.PhanQuyenNhanSu = GetPhanQuyen();
            ViewBag.UserId = GetUser()?.Id ?? Guid.Empty;
            return ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "TongQuan.cshtml");
        }

        [HttpGet] public IActionResult DaoTao() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "DaoTao.cshtml");          // QuyetDinhDaoTaoBoiDuong
        [HttpGet] public IActionResult KhenThuong() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "KhenThuong.cshtml");  // KhenThuongKyLuat
        [HttpGet] public IActionResult ChucVu() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "ChucVu.cshtml");
        [HttpGet] public IActionResult ChucDanh() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "ChucDanh.cshtml");
        [HttpGet] public IActionResult CaLamViec() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "CaLamViec.cshtml");
        [HttpGet] public IActionResult LoaiHopDong() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "LoaiHopDong.cshtml");

        // Màn của phân hệ khác dùng trong Nhân sự (Dự án / Công việc): thao tác bên trong vẫn xét quyền controller gốc của chúng
        [HttpGet] public IActionResult DiemHieuQua() { ViewBag.Khoi = "diemhq"; return ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "DiemHieuQua.cshtml"); }  // QuanLyDuAn/PhanHeKhoi?w=diemhq
        [HttpGet] public IActionResult DuyetGio() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "DuyetGio.cshtml");      // QuanLyCongViec/DuyetGioCong
        [HttpGet] public IActionResult DinhMucGio() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "DinhMucGio.cshtml");  // QuanLyCongViec/DinhMucNhapLieu
        [HttpGet] public IActionResult NguonLuc() => ManPhanHeKhung(PH_NS, TEN_NS, V_NS + "NguonLuc.cshtml");      // QuanLyDuAn/NguonLuc
    }
}
