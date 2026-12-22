using System;
using System.Collections.Generic;
using System.Linq;

namespace MODELS.COMMON
{
    /// <summary>
    /// 07/12/2026 — «＋ Thêm» danh mục ngay trong ô chọn của màn nghiệp vụ (chủ dự án: «những gì liên quan đến thao tác bổ sung đến quản lý thì cho gọi
    /// trực tiếp trong chức năng đó» — sau khi chỉ còn admin quản lý danh mục). Chỉ THÊM giá trị mới (trùng tên → dùng lại bản có sẵn);
    /// sửa / xoá / gộp danh mục vẫn chỉ admin. Quyền dùng chung: được thêm khi có Thêm hoặc Sửa ở MỘT màn nghiệp vụ dùng danh mục đó (không tạo quyền mới).
    /// Khoá = tên controller danh mục (không hậu tố) như trong URL ô chọn (/ChucDanh/GetAllCombobox…). Bảng/cột ghi ở SP dbo.sp_DM_ThemNhanh.
    /// </summary>
    public static class DanhMucThemNhanh
    {
        private static readonly string[] NS = { "thongtinnhansu", "quyetdinhnhansu", "khenthuongkyluat", "quyetdinhdaotaoboiduong", "thongtinnhansu_phuluchopdong" };
        private static readonly string[] TS = { "thongtintaisan", "taisandangquanly", "thongtintaisan_muagiao" };
        private static readonly string[] DA = { "quanlyduan", "kehoach" };
        private static readonly string[] TC = { "quanlythu", "quanlychi", "ketoan", "quanlytamung", "quanlydenghithanhtoan", "quanlythanhtoantamung" };

        public static readonly Dictionary<string, string[]> Goc = new(StringComparer.OrdinalIgnoreCase)
        {
            ["chucdanh"] = NS, ["nhomchucdanh"] = NS, ["chucvu"] = NS, ["loaihopdonglaodong"] = NS, ["hinhthucdaotao"] = NS,
            ["hinhthuckhenthuong"] = NS, ["danhhieukhenthuong"] = NS, ["dantoc"] = NS, ["tongiao"] = NS,
            ["loaitaisan"] = TS, ["chungloaitaisan"] = TS, ["hangsanxuat"] = TS, ["donvitinh"] = TS.Concat(TC).Concat(new[] { "hanghoa" }).ToArray(),
            ["loaiduan"] = DA, ["giaidoanduan"] = DA, ["congviectronggiaidoan"] = DA, ["loaihoso"] = DA.Concat(new[] { "hosoduan" }).ToArray(),
            ["loaitaichinh"] = TC, ["lydo"] = TC, ["phanloaithuchi"] = TC, ["nganhang"] = TC.Concat(NS).ToArray(),
            ["loaicongviec"] = new[] { "quanlycongviec" }, ["loaihopdong"] = DA.Concat(TC).ToArray(), ["loaihanghoa"] = new[] { "hanghoa", "banhang" },
        };

        /// <summary>Tên controller gốc (dạng "xxxcontroller") của các màn nghiệp vụ cho phép thêm loại này; rỗng = loại không hỗ trợ.</summary>
        public static IEnumerable<string> ControllerGoc(string? loai)
            => loai != null && Goc.TryGetValue(loai.Trim(), out var ds) ? ds.Select(x => x + "controller") : Enumerable.Empty<string>();
    }

    public class DanhMucThemNhanhRequest
    {
        public string? Loai { get; set; }
        public string? Ten { get; set; }
        /// <summary>Tham số đọc của ô chọn (JSON object) — để gắn cột cấp trên (GiaiDoanId, ChungLoaiTaiSanId…).</summary>
        public string? ThamSo { get; set; }
        /// <summary>Màn đang thao tác (đường dẫn) — ghi nhật ký.</summary>
        public string? Nguon { get; set; }
    }
}
