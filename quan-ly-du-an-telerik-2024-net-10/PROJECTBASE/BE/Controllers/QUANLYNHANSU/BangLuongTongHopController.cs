using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;
using REPONSITORY.QUANLYNHANSU.BANGLUONGTONGHOP;
using REPONSITORY.QUANLYNHANSU.PHIEUINLUONG;
using REPONSITORY.QUANLYNHANSU.THONGTINNHANSU;
using REPONSITORY.THONGKE.THONGKEGIOCONG;
using System.Globalization;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public class BangLuongTongHopController : BaseController<BangLuongTongHopController>
    {
        private readonly IBangLuongTongHopService _service;
        private readonly IThongTinNhanSuService _thongTinNhanSuService;
        private readonly IPhieuInLuongService _phieuInLuongService;
        private readonly ITHONGKESOGIOCONGService _thongKeGioCongService;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public BangLuongTongHopController(
            IBangLuongTongHopService service,
            IThongTinNhanSuService thongTinNhanSuService,
            IPhieuInLuongService phieuInLuongService,
            ITHONGKESOGIOCONGService thongKeGioCongService,
            IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _thongTinNhanSuService = thongTinNhanSuService;
            _phieuInLuongService = phieuInLuongService;
            _thongKeGioCongService = thongKeGioCongService;
            _webHostEnvironment = webHostEnvironment;
        }

        // Dòng dữ liệu cho sheet "Tiền lương và phụ cấp" — tên field KHỚP CHÍNH XÁC marker &=TienLuongPhuCap.*
        public class TienLuongPhuCapRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string MaNS { get; set; } = "";
            public string VTVL { get; set; } = "";
            public string ThanhTien { get; set; } = "";
            public string BaoHiem10_5 { get; set; } = "";
            public string ChamCong { get; set; } = "";
            public string ThucLanh { get; set; } = "";
            public string ComTrua { get; set; } = "";
            public string XangXe { get; set; } = "";
            public string Thuong { get; set; } = "";
            public string TongPhuCap { get; set; } = "";
            public string TongLuongThucLanh { get; set; } = "";
            public string TamUngDA { get; set; } = "";
            public string ThucNhan { get; set; } = "";
            public string TamUngLuong { get; set; } = "";
            public string ThanhToan { get; set; } = "";
        }

        // Dòng cho sheet "BHXH" — tên field KHỚP marker &=BHXH.*
        public class BhxhRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string MaNS { get; set; } = "";
            public string QuyLuong { get; set; } = "";
            public string BhxhNld { get; set; } = "";
            public string BhxhDv { get; set; } = "";
            public string BhytNld { get; set; } = "";
            public string BhytDv { get; set; } = "";
            public string BhtnNld { get; set; } = "";
            public string BhtnDv { get; set; } = "";
            public string TongNld { get; set; } = "";
            public string TongDv { get; set; } = "";
            public string Tong { get; set; } = "";
        }

        // Sheet "CTV" — field khớp &=CTV.*
        public class CtvRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string MaNS { get; set; } = "";
            public string MucKhoan { get; set; } = "";
            public string TangThem { get; set; } = "";
            public string TongCong { get; set; } = "";
            public string TamUng { get; set; } = "";
            public string TongThucLanh { get; set; } = "";
            public string GhiChu { get; set; } = "";
        }

        // Sheet "PC THEM GIO" — field khớp &=ThemGio.*
        public class ThemGioRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string LuongCB { get; set; } = "";
            public string LuongGio { get; set; } = "";
            public string SoGio { get; set; } = "";
            public string TienOt { get; set; } = "";
            public string GhiChu { get; set; } = "";
        }

        // Sheet "ThongKeGioCong" — field khớp &=GioCong.*
        public class GioCongRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string VTVL { get; set; } = "";
            public string NgayChuan { get; set; } = "";
            public string NgayThucTe { get; set; } = "";
            public string GioCong { get; set; } = "";
            public string NghiHuong { get; set; } = "";
            public string NghiKhongHuong { get; set; } = "";
            public string WFH { get; set; } = "";
        }

        // Sheet "THONGKE OT" — field khớp &=OT.*
        public class OtRow
        {
            public int STT { get; set; }
            public string HoTen { get; set; } = "";
            public string VTVL { get; set; } = "";
            public string OtThuong { get; set; } = "";
            public string OtCuoiTuan { get; set; } = "";
            public string OtLe { get; set; } = "";
            public string TongGio { get; set; } = "";
            public string TienOt { get; set; } = "";
        }

        // Sheet "Tong NS theo phong" — field khớp &=TongPhong.*
        public class TongPhongRow
        {
            public int STT { get; set; }
            public string Nhom { get; set; } = "";
            public int SoNS { get; set; }
            public string TongChi { get; set; } = "";
            public string TongThucLinh { get; set; } = "";
        }

        private static decimal Num(string? val)
        {
            if (string.IsNullOrWhiteSpace(val)) return 0m;
            var s = val.Trim().Replace(".", "").Replace(",", ".");
            return decimal.TryParse(s, NumberStyles.Any, CultureInfo.InvariantCulture, out var n) ? n : 0m;
        }

        private static string Fmt(decimal v) => v == 0m ? "" : v.ToString("#,##0.##", CultureInfo.GetCultureInfo("vi-VN"));

        private static string Clean(string? v) => string.IsNullOrWhiteSpace(v) || v.Trim() == "0" ? "" : v;

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(PostPayrollGetListPagingRequest request)
        {
            try
            {
                int nam = request?.Nam ?? DateTime.Now.Year;
                int thang = request?.Thang ?? DateTime.Now.Month;
                var thangNam = new DateTime(nam, thang, 1);

                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\NhanSu\Luong\BangLuongTongHop.xlsx");
                if (!System.IO.File.Exists(templateFullPath))
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy file template bảng lương tổng hợp."));
                }

                // 1) Lấy danh sách nhân sự của kỳ lương (để biết NhanSuId + thứ tự)
                var listReq = request ?? new PostPayrollGetListPagingRequest();
                listReq.Nam = nam;
                listReq.Thang = thang;
                listReq.PageIndex = 1;
                listReq.RowPerPage = 100000; // lấy toàn bộ nhân sự trong kỳ

                var listResp = _thongTinNhanSuService.GetListPayroll(listReq);
                var danhSach = new List<PayrollMonthModel>();
                if (listResp?.Data?.Data != null)
                {
                    // Data là object (boxed List) -> round-trip JSON cho an toàn kiểu
                    var json = JsonConvert.SerializeObject(listResp.Data.Data);
                    danhSach = JsonConvert.DeserializeObject<List<PayrollMonthModel>>(json) ?? new List<PayrollMonthModel>();
                }

                // Giờ công: lấy từ chính Thống kê giờ công (sp_ThongKe_SoGioCongNhanVien) — đúng công thức ThongKeSoGioCong, có phòng ban
                var gioCongList = new List<MODELThongKeSoGioCong>();
                var phongBanMap = new Dictionary<string, string>();
                var gcResp = _thongKeGioCongService.ThongKeSoGioCongNhanVien(new GetListThongKeSoGioCongRequest
                {
                    Nam = nam,
                    Thang = thang,
                    TuNgay = thangNam,
                    DenNgay = thangNam.AddMonths(1).AddDays(-1),
                    RowPerPage = 100000,
                    PageIndex = 1
                });
                if (gcResp?.Data?.Data != null)
                {
                    var gjson = JsonConvert.SerializeObject(gcResp.Data.Data);
                    gioCongList = JsonConvert.DeserializeObject<List<MODELThongKeSoGioCong>>(gjson) ?? new List<MODELThongKeSoGioCong>();
                    foreach (var g in gioCongList)
                        if (!string.IsNullOrWhiteSpace(g.HoTen) && !phongBanMap.ContainsKey(g.HoTen))
                            phongBanMap[g.HoTen] = g.TenPhongBan ?? "";
                }

                // 2) Mỗi nhân sự: tính lại bằng SP GetPhieuInLuong (đã kiểm khớp mẫu) rồi map vào marker
                var rows = new List<TienLuongPhuCapRow>();
                var bhxhRows = new List<BhxhRow>();
                var ctvRows = new List<CtvRow>();
                var themGioRows = new List<ThemGioRow>();
                var otRows = new List<OtRow>();
                var phongAgg = new Dictionary<string, decimal[]>(); // [SoNS, TongChi, TongThucLinh]
                int stt = 0;
                int sttCtv = 0;
                int sttTg = 0;
                int sttOt = 0;
                string luongToiThieuVung = "";
                string soNgayLamViecChung = "";

                foreach (var ns in danhSach)
                {
                    if (ns == null || ns.NhanSuId == Guid.Empty) continue;

                    var pl = _phieuInLuongService.GetPhieuInLuong(new GetPhieuInLuongRequest
                    {
                        NhanSuId = ns.NhanSuId,
                        ThangNam = thangNam
                    });
                    if (pl == null || pl.Error || pl.Data == null) continue;

                    var p = pl.Data;
                    if (string.IsNullOrEmpty(luongToiThieuVung)) luongToiThieuVung = Clean(p.LuongToiThieuVung);
                    if (string.IsNullOrEmpty(soNgayLamViecChung)) soNgayLamViecChung = Clean(p.SoNgayTieuChuan);

                    decimal luongCb = Num(p.LuongCoBan);
                    decimal bhNld = Num(p.TienBhNld);
                    decimal thieuCong = Num(p.TienThieuCong);
                    decimal tongPhuCap = Num(p.TongPhuCap);
                    decimal tamUngDA = Num(p.TongUngDaNgay);
                    decimal tamUngLuong = Num(p.TienTamUng);

                    decimal luongCbThucLanh = luongCb - thieuCong - bhNld;      // H = (LuongCB điều chỉnh công) - BH
                    if (luongCbThucLanh < 0) luongCbThucLanh = 0;
                    decimal tongThucLanhVaPC = luongCbThucLanh + tongPhuCap;    // M = H + Tổng PC
                    decimal thucNhan = tongThucLanhVaPC + tamUngDA;            // O = M + Tạm ứng DA
                    decimal thanhToan = thucNhan - tamUngLuong;                // Q = O - Tạm ứng lương

                    rows.Add(new TienLuongPhuCapRow
                    {
                        STT = ++stt,
                        HoTen = p.HoTen ?? ns.HoTen ?? "",
                        MaNS = p.MaNhanSu ?? ns.MaNhanSu ?? "",
                        VTVL = p.ViTriViecLam ?? ns.VTVL ?? "",
                        ThanhTien = Clean(p.LuongCoBan),
                        BaoHiem10_5 = Clean(p.TienBhNld),
                        ChamCong = Clean(p.SoNgayLamViec),
                        ThucLanh = Fmt(luongCbThucLanh),
                        ComTrua = Clean(p.PcComTrua),
                        XangXe = Clean(p.PcXangXe),
                        Thuong = Clean(p.TienOt),
                        TongPhuCap = Clean(p.TongPhuCap),
                        TongLuongThucLanh = Fmt(tongThucLanhVaPC),
                        TamUngDA = Fmt(tamUngDA),
                        ThucNhan = Fmt(thucNhan),
                        TamUngLuong = Fmt(tamUngLuong),
                        ThanhToan = Fmt(thanhToan)
                    });

                    // Sheet BHXH: tách BHXH/BHYT/BHTN theo tỷ lệ chuẩn; CTV = 0
                    bool isCtv = p.IsCongTacVien;
                    bhxhRows.Add(new BhxhRow
                    {
                        STT = stt,
                        HoTen = p.HoTen ?? ns.HoTen ?? "",
                        MaNS = p.MaNhanSu ?? ns.MaNhanSu ?? "",
                        QuyLuong = isCtv ? "" : Clean(p.LuongCoBan),
                        BhxhNld = isCtv ? "" : Fmt(Math.Round(luongCb * 0.08m, 0)),
                        BhxhDv = isCtv ? "" : Fmt(Math.Round(luongCb * 0.175m, 0)),
                        BhytNld = isCtv ? "" : Fmt(Math.Round(luongCb * 0.015m, 0)),
                        BhytDv = isCtv ? "" : Fmt(Math.Round(luongCb * 0.03m, 0)),
                        BhtnNld = isCtv ? "" : Fmt(Math.Round(luongCb * 0.01m, 0)),
                        BhtnDv = isCtv ? "" : Fmt(Math.Round(luongCb * 0.01m, 0)),
                        TongNld = isCtv ? "" : Clean(p.TienBhNld),
                        TongDv = isCtv ? "" : Clean(p.TienBhCty),
                        Tong = isCtv ? "" : Clean(p.TongTienBh)
                    });

                    // Sheet CTV: chỉ cộng tác viên
                    if (isCtv)
                    {
                        decimal tienOtCtv = Num(p.TienOt);
                        bhxhRows[bhxhRows.Count - 1].QuyLuong = ""; // CTV không có BH (giữ trống)
                        ctvRows.Add(new CtvRow
                        {
                            STT = ++sttCtv,
                            HoTen = p.HoTen ?? ns.HoTen ?? "",
                            MaNS = p.MaNhanSu ?? ns.MaNhanSu ?? "",
                            MucKhoan = Clean(p.LuongCoBan),
                            TangThem = Clean(p.TienOt),
                            TongCong = Fmt(luongCb + tienOtCtv),
                            TamUng = Clean(p.TienTamUng),
                            TongThucLanh = Clean(p.ThucLinh),
                            GhiChu = ""
                        });
                    }

                    // Sheet PC THEM GIO: người có giờ OT
                    if (Num(p.TongGioOT) > 0)
                    {
                        themGioRows.Add(new ThemGioRow
                        {
                            STT = ++sttTg,
                            HoTen = p.HoTen ?? ns.HoTen ?? "",
                            LuongCB = Clean(p.LuongCoBan),
                            LuongGio = Clean(p.LuongGio),
                            SoGio = Clean(p.TongGioOT),
                            TienOt = Clean(p.TienOt),
                            GhiChu = ""
                        });
                    }

                    string vtvl = p.ViTriViecLam ?? ns.VTVL ?? "(Chưa phân loại)";

                    // Sheet THONGKE OT: người có OT
                    if (Num(p.TongGioOT) > 0)
                    {
                        otRows.Add(new OtRow
                        {
                            STT = ++sttOt,
                            HoTen = p.HoTen ?? ns.HoTen ?? "",
                            VTVL = vtvl,
                            OtThuong = Clean(p.SoGioOT),
                            OtCuoiTuan = Clean(p.SoGioCongOTWeekend),
                            OtLe = Clean(p.SoGioOTLe),
                            TongGio = Clean(p.TongGioOT),
                            TienOt = Clean(p.TienOt)
                        });
                    }

                    // Gộp theo phòng ban (từ Thống kê giờ công); nếu thiếu thì theo VTVL
                    string nhom = phongBanMap.TryGetValue(p.HoTen ?? "", out var pb) && !string.IsNullOrWhiteSpace(pb) ? pb : vtvl;
                    if (!phongAgg.ContainsKey(nhom)) phongAgg[nhom] = new decimal[3];
                    phongAgg[nhom][0] += 1;
                    phongAgg[nhom][1] += tongThucLanhVaPC;
                    phongAgg[nhom][2] += Num(p.ThucLinh);
                }

                var tongPhongRows = new List<TongPhongRow>();
                int sttTp = 0;
                foreach (var kv in phongAgg)
                {
                    tongPhongRows.Add(new TongPhongRow
                    {
                        STT = ++sttTp,
                        Nhom = kv.Key,
                        SoNS = (int)kv.Value[0],
                        TongChi = Fmt(kv.Value[1]),
                        TongThucLinh = Fmt(kv.Value[2])
                    });
                }

                // 3) Bind vào template qua WorkbookDesigner (smart markers)
                WorkbookDesigner designer = new WorkbookDesigner();
                designer.Workbook = new Workbook(templateFullPath);
                Worksheet ws = designer.Workbook.Worksheets[0];
                ws.Replace("<<LuongToiThieuVung>>", luongToiThieuVung);
                ws.Replace("<<SoNgayLamViec>>", soNgayLamViecChung);
                designer.SetDataSource("TienLuongPhuCap", rows);
                designer.SetDataSource("BHXH", bhxhRows);
                designer.SetDataSource("CTV", ctvRows);
                designer.SetDataSource("ThemGio", themGioRows);
                designer.SetDataSource("GioCong", gioCongList);
                designer.SetDataSource("OT", otRows);
                designer.SetDataSource("TongPhong", tongPhongRows);
                designer.Process(false);

                string base64 = "";
                using (MemoryStream ms = new MemoryStream())
                {
                    designer.Workbook.Save(ms, SaveFormat.Xlsx);
                    base64 = Convert.ToBase64String(ms.ToArray());
                }

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = base64,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi Export BangLuongTongHop"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
