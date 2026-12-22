using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYTAISAN
{
    // 06/12/2026 — Bảng quản lý tài sản 360° (tab «Quản lý» màn Thông tin tài sản + khối «Tài sản của tôi» màn Tài sản đang quản lý).
    // POST /ThongTinTaiSan/QuanLyApi/{lệnh}?toi=1
    //   toi = 0: bảng toàn công ty — cần quyền Xem «Thông tin tài sản» (BE api/thongtintaisan/ql-doc kiểm lần nữa).
    //   toi = 1: «của tôi» — mọi tài khoản; SP dbo.sp_TS_QUANLY chỉ cho thao tác trên tài sản mình giữ / được giao quản lý
    //            (trưởng phòng được giao quản lý → bàn giao cho nhân viên; quản lý tài sản = quyền Cập nhật màn này hoặc ceo).
    // Không tạo quyền mới, không controller mới (partial).
    public partial class ThongTinTaiSanController
    {
        // 09/12/2026 — thêm lệnh luân chuyển + QR mobile (BE định tuyến sang sp_TS_LUANCHUYEN).
        private static readonly HashSet<string> _qlFeDoc = new(StringComparer.OrdinalIgnoreCase)
            { "tong", "ds", "hoso", "hoso-ls", "chon-ns", "chon-duan", "cauhinh", "kiemke-dot-ds", "kiemke-dot-luu", "canhbao", "qr-ma", "qr-doimoi",
              "nhucau-ds", "nhucau-denghi", "nhucau-xong", "nhucau-huy" };
        private static readonly HashSet<string> _qlFeToi = new(StringComparer.OrdinalIgnoreCase)
            { "cuatoi", "ds", "hoso", "chon-ns", "chon-duan", "cauhinh", "bangiao", "nhan", "thuhoi", "xacnhan", "phanbo-duan", "nhac", "hoso-luu", "hoso-phuchoi", "cauhinh-luu",
              "scan-ngucanh", "xuat-duan", "nhan-duan", "chuyen-thang", "tra-kho", "bao-hong", "kiemke-ghi", "kiemke-dot-ds" };

        [HttpPost]
        public async Task<IActionResult> QuanLyApi(string id, int toi = 0)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                bool laToi = toi == 1 || !_qlFeDoc.Contains(id);
                if (laToi ? !_qlFeToi.Contains(id) : !_qlFeDoc.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                if (!laToi)
                {
                    var q = GetPhanQuyen();
                    if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem tài sản toàn công ty.");
                }
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("thongtintaisan/" + (laToi ? "ql-toi/" : "ql-doc/") + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
