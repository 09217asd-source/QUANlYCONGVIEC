namespace MODELS.COMMON
{
    // ===== QUYỀN THEO PHÂN HỆ — DÙNG CHUNG FE + BE (30/11/2026) =====
    // Mỗi phân hệ (cửa sổ phân hệ gắn ?sbph=… và header X-SB-PH) xét quyền theo MỘT controller gốc cho toàn bộ chức năng bên trong,
    // kể cả màn/thao tác thuộc controller khác. FE (Helpers/Common.ControllerXetQuyen) và BE (Helper/AttributePermission) cùng đọc danh sách này,
    // nên người chỉ có quyền phân hệ (vd Kế toán) không bị BE từ chối dữ liệu của màn nhúng (Quản lý thu, Bảng lương…).
    // Chỉ áp cho controller THUỘC phân hệ; controller ngoài danh sách vẫn xét theo quyền của chính nó.
    public static class PhanHeQuyen
    {
            public static readonly Dictionary<string, (string Goc, string[] Ten, string[] TienTo)> DanhSach = new(StringComparer.OrdinalIgnoreCase)
            {
                ["ketoan"] = ("ketoancontroller",
                    new[] { "ketoan", "hoadondientu", "quanlythu", "quanlychi", "quanlydenghithanhtoan", "quanlydenghithanhtoan_chitiet", "quanlytamung",
                            "quanlythanhtoantamung", "quanlythanhtoantamung_chitiet", "thongtintaisan", "taisandangquanly", "taisancanxuly", "payroll",
                            "dashboardtaichinh", "taikhoankekoan", "taikhoanketoan", "quytrinhxulyphieutaichinh", "qtxlptc_thanhphanthamgia",
                            "bangluong", "phieuinluong", "luongkhoan", "khenthuongkyluat" },
                    Array.Empty<string>()),
                // 07/12/2026: gốc Lương = payrollcontroller (trước là «luongcontroller» — KHÔNG có dòng SYS_MENU/PHANQUYEN nên trong cửa sổ Lương FE ẩn
                // Thêm/Sửa với mọi người trừ admin). Quyền lương thật cấp qua payroll (Sổ lương /Payroll/*, nhóm «Lương»). «bangcong» bỏ khỏi danh sách:
                // Bảng công xét theo quyền riêng của nó như trước (chủ dự án đã bỏ Bảng công của hienltt), không theo quyền lương.
                ["luong"] = ("payrollcontroller",
                    new[] { "luong", "bangluong", "bangluongtonghop", "bangluongchinhly", "phieuinluong", "luongkhoan", "ngachluong", "bacluong", "hesoluong",
                            "mucluongcoso", "quatrinhluong", "payroll", "payrollallowance", "payrollconfig", "insuranceconfig", "nguoiky", "salarygradehistory",
                            "pccomtrua", "pcdochai", "pckhac", "pcxangxe", "phucapky", "thangcong" },
                    Array.Empty<string>()),
                // Quản lý tài sản / Nhân sự (cửa sổ sb-phanhe-ts-ns.js gửi sbph=taisan|nhansu): xét theo controller đầu của phân hệ
                ["taisan"] = ("thongtintaisancontroller",
                    new[] { "thongtintaisan", "taisandangquanly", "taisancanxuly", "quanlyxe", "chungloaitaisan", "loaitaisan", "trangthaitaisan", "hangsanxuat", "donvitinh" },   // 07/12: + đơn vị tính
                    Array.Empty<string>()),
                ["nhansu"] = ("thongtinnhansucontroller",
                    new[] { "thongtinnhansu", "dashboardnhansu", "quyetdinhdaotaoboiduong", "quyetdinhnhansu", "phepton", "hopdongphuluc", "khenthuongkyluat", "chucvu", "chucdanh", "nhomchucdanh", "calamviec",
                            "loaihopdong", "loaihopdonglaodong", "nghiphep", "vitrivieclam", "phongban", "hinhthucdaotao", "hinhthuckhenthuong", "danhhieukhenthuong",
                            "dantoc", "tongiao", "quoctich", "moiquanhe" },   // 07/12: dantoc/tongiao/quoctich/moiquanhe = màn danh mục sửa tại chỗ
                    Array.Empty<string>()),
                // Chấm công (sb-phanhe-chamcong.js) / Công việc (sb-phanhe-congviec.js): xét theo controller gốc của phân hệ
                ["chamcong"] = ("quanlychamcongcontroller",
                    new[] { "quanlychamcong", "chamcongtaihientruong", "dulieuchamcong", "chamcong", "chamcongchinhly", "chamcongnhansuchinhly", "bangchamcongtheogiotonggio", "calamviec", "noilamviecchinhly" },   // 07/12: + nơi làm việc chỉnh lý
                    Array.Empty<string>()),
                ["congviec"] = ("quanlycongvieccontroller",
                    new[] { "quanlycongviecpro", "trangthaicongviec", "dashboardcongviec", "dangkylichcongtac", "dangkylichcongtac_thanhphan", "thongkeketquacongviec" },
                    new[] { "quanlycongviec", "quanlicongviec" }),
                ["duan"] = ("quanlyduancontroller",
                    new[] { "cayduan", "cayduan_chiphi", "cayhosoduan", "kehoach", "kehoachchiphi", "phancongduan", "hosoduan", "hosokythuat", "theodoiduan",
                            "tiendoduan", "thongkeduan", "thongkeketquacongviec", "chiphiduan", "ghinhanchiphithuctduan", "ghinhanchiphithuctteduan",
                            "ghinhanchiphithucteduan", "trangthaicongviec", "quytrinhlamviec", "thanhphanthamgia", "chudautu", "giaidoanduan", "loaiduan" },
                    new[] { "quanlyduan", "quanlycongviec", "quanlicongviec" }),
            };

        // 07/12/2026 — DANH MỤC CHỈ ADMIN QUẢN LÝ (DOCUMENTS/HeThong/go_quyen_quantri_danhmuc_hethong_07-12.sql): danh mục nằm trong cửa sổ phân hệ
        // chỉ được XEM theo quyền phân hệ; Thêm/Sửa/Xoá/Duyệt xét theo quyền RIÊNG của danh mục (nay chỉ admin) — bịt lỗ «có Thêm ở màn gốc phân hệ
        // là sửa được danh mục». Thiếu giá trị thì «＋ Thêm» trong ô chọn (DanhMucThemNhanh). Danh sách = menu «Danh mục» + «07. Danh mục – Thiết lập»
        // giao với các phân hệ (trừ màn nghiệp vụ quanlyxe / baocaocongtac / dangkylichcongtac_thanhphan).
        public static readonly HashSet<string> DanhMucChiXem = new(StringComparer.OrdinalIgnoreCase)
        {
            "chucvu", "chucdanh", "nhomchucdanh", "loaihopdong", "loaihopdonglaodong", "phongban", "hinhthucdaotao", "hinhthuckhenthuong", "danhhieukhenthuong",
            "dantoc", "tongiao", "quoctich", "moiquanhe", "loaitaisan", "donvitinh", "giaidoanduan", "loaiduan", "hesoluong", "quytrinhxulyphieutaichinh"
        };
        /// <summary>Controller (có/không hậu tố "controller") là danh mục chỉ xem khi mở trong phân hệ.</summary>
        public static bool LaDanhMucChiXem(string? controller)
        {
            if (string.IsNullOrWhiteSpace(controller)) return false;
            var c = controller.Trim().ToLowerInvariant(); if (c.EndsWith("controller")) c = c[..^"controller".Length];
            return DanhMucChiXem.Contains(c);
        }

        public static bool CoPhanHe(string? ph) => !string.IsNullOrWhiteSpace(ph) && DanhSach.ContainsKey(ph.Trim());

        /// <summary>Controller cần xét quyền (dạng "xxxcontroller"): controller gốc của phân hệ nếu controller thuộc phân hệ; ngược lại giữ nguyên.</summary>
        public static string ControllerXetQuyen(string controller, string? ph)
        {
            if (string.IsNullOrWhiteSpace(controller) || !CoPhanHe(ph)) return controller;
            var c = controller.Trim().ToLowerInvariant(); var ten = c.EndsWith("controller") ? c[..^"controller".Length] : c;
            var cfg = DanhSach[ph!.Trim()];
            return cfg.Ten.Contains(ten) || cfg.TienTo.Any(t => ten.StartsWith(t)) ? cfg.Goc : controller;
        }
    }
}
