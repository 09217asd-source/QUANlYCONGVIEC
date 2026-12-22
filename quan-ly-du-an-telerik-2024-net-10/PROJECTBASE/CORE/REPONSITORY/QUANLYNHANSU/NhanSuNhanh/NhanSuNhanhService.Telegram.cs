using MODELS;
using System;
using System.Linq;
using System.Text.RegularExpressions;

namespace REPONSITORY.QUANLYNHANSU.NHANSUNHANH
{
    // 14/12/2026 — Tài khoản Telegram trong hồ sơ nhân sự (popup Thêm / Sửa ThongTinNhanSu).
    // Có tên Telegram → thông báo nhắn theo tên; không có → nhắn theo SĐT hồ sơ. Lưu ở HR_NHANSU_TELEGRAM + đồng bộ HT_TAIKHOAN_TELEGRAM
    // của tài khoản gắn hồ sơ. SQL: DOCUMENTS/HeThong/Telegram/telegram_hoso_nhansu_14-12.sql
    public partial class NhanSuNhanhService
    {
        // Cùng quy tắc TelegramKetNoi.ChuanTen (BE): bỏ @ / link t.me, 5–32 ký tự chữ, số, gạch dưới, bắt đầu bằng chữ.
        public static string ChuanTenTelegram(string? s)
        {
            var t = (s ?? "").Trim();
            t = Regex.Replace(t, @"^(https?://)?(www\.)?(t\.me|telegram\.me)/", "", RegexOptions.IgnoreCase).TrimStart('@').Trim().Trim('/');
            return Regex.IsMatch(t, @"^[A-Za-z][A-Za-z0-9_]{4,31}$") ? t : "";
        }

        /// <summary>14/12 — tab «Telegram» Thông tin nhân sự: thống kê + danh sách (DS) · xoá lỗi tra sau khi sửa SĐT (TRALAI). SQL telegram_nhansu_ds_14-12.sql</summary>
        public BaseResponse<object> TelegramDs(string lenh, NhanSuNhanhRequest r)
        {
            try
            {
                r ??= new();
                var ds = Goi("dbo.sp_HR_NhanSu_TelegramDs", ("@iLenh", lenh), ("@iUserName", Nguoi), ("@iTim", string.IsNullOrWhiteSpace(r.Tim) ? null : r.Tim.Trim()), ("@iNhanSuId", r.Id));
                if (lenh == "TRALAI") return Ok(T(ds, 0).FirstOrDefault());
                return Ok(new { ThongKe = T(ds, 0).FirstOrDefault(), Ds = T(ds, 1) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> Telegram(string lenh, NhanSuNhanhRequest r)
        {
            try
            {
                r ??= new();
                var ma = string.IsNullOrWhiteSpace(r.Tim) ? null : r.Tim.Trim();
                if (lenh == "DOC")
                    return Ok(T(Goi("dbo.sp_HR_NhanSu_Telegram", ("@iLenh", "DOC"), ("@iNhanSuId", r.Id), ("@iMaNhanSu", ma), ("@iUserName", Nguoi)), 0).FirstOrDefault());
                var vao = (r.GiaTri ?? "").Trim();
                var ten = ChuanTenTelegram(vao);
                if (vao != "" && ten == "") throw new Exception("Tên Telegram không hợp lệ (5–32 ký tự chữ, số, gạch dưới; không cần @).");
                return Ok(T(Goi("dbo.sp_HR_NhanSu_Telegram", ("@iLenh", "LUU"), ("@iNhanSuId", r.Id), ("@iMaNhanSu", ma),
                    ("@iTen", ten == "" ? null : ten), ("@iUserName", Nguoi), ("@iGui", r.TgGui)), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
