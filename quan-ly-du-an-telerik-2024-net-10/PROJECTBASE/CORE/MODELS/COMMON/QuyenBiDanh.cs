using MODELS.HETHONG.TAIKHOAN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;

namespace MODELS.COMMON
{
    /// <summary>13/12/2026 — hướng B «PayrollController → phân hệ Lương» (chủ dự án «Làm 2 đợt»): mã quyền đổi tên trong thời gian chuyển tiếp
    /// là BÍ DANH của nhau — danh sách quyền hiệu lực có mã nào thì có luôn mã kia với HỢP quyền hai mã (kể cả dòng hạn chế «qr:»).
    /// Mọi nơi đang xét «payrollcontroller» (FE, BE, CORE) tự nhận «luong_dulieucontroller» và ngược lại. SQL: fn_HT_QuyenHieuLuc_Ma (cùng ngày).
    /// Gỡ mã cũ: bỏ cặp khỏi BI_DANH sau khi đổi hết chỗ xét sang mã mới.</summary>
    public static class QuyenBiDanh
    {
        public static readonly (string Cu, string Moi)[] BI_DANH = { ("payrollcontroller", "luong_dulieucontroller") };

        public static List<MODELPhanQuyen> Gop(List<MODELPhanQuyen>? ds)
        {
            if (ds == null || ds.Count == 0) return ds ?? new List<MODELPhanQuyen>();
            foreach (var (cu, moi) in BI_DANH)
            {
                GopMot(ds, cu, moi);
                GopMot(ds, "qr:" + cu, "qr:" + moi);
            }
            return ds;
        }

        private static void GopMot(List<MODELPhanQuyen> ds, string a, string b)
        {
            var hai = ds.Where(x => x?.ControllerName != null && (x.ControllerName.Equals(a, StringComparison.OrdinalIgnoreCase) || x.ControllerName.Equals(b, StringComparison.OrdinalIgnoreCase))).ToList();
            if (hai.Count == 0) return;
            bool xem = hai.Any(x => x.IsXem), them = hai.Any(x => x.IsThem), sua = hai.Any(x => x.IsCapNhat), xoa = hai.Any(x => x.IsXoa), duyet = hai.Any(x => x.IsDuyet), tk = hai.Any(x => x.IsThongKe);
            var ttct = hai.Select(x => x.ThanhPhanCongTac).FirstOrDefault(x => !string.IsNullOrEmpty(x));
            ds.RemoveAll(x => hai.Contains(x));
            foreach (var ten in new[] { a, b })
                ds.Add(new MODELPhanQuyen { ControllerName = ten, IsXem = xem, IsThem = them, IsCapNhat = sua, IsXoa = xoa, IsDuyet = duyet, IsThongKe = tk, ThanhPhanCongTac = ttct });
        }
    }
}
