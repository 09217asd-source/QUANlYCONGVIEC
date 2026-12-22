using System;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using FE.Constants;

namespace FE.Helpers
{
    // 03/12/2026 — Menu trái không còn bị trống «lâu lâu»:
    // Trước đây menu chỉ dựng từ bộ đệm {user}_menu / {user}_grouprole (hết hạn cố định 60 phút) và chỉ được nạp lại khi trang gọi GetPhanQuyen().
    // Trang không gọi GetPhanQuyen (hoặc lần gọi API lỗi) đúng lúc bộ đệm vừa hết → menu chỉ còn mục Administrator.
    // Nay: (1) menu trái tự nạp lại từ BE khi thiếu (dùng token trong {user}_info, sống 12 giờ);
    //      (2) mỗi lần nạp được thì lưu thêm bản dự phòng {user}_menu_bk / _grouprole_bk (12 giờ) → BE chậm/lỗi vẫn hiện menu gần nhất.
    public static class MenuTai
    {
        private static readonly InMemoryCache _c = new();
        private const int PHUT_BK = 60 * 12;

        // 06/12/2026: sau khi đổi bố cục ở /Menu › Bố cục (thứ tự / nhóm / tên / ẩn hiện) → mọi người nạp lại menu ở lần mở trang tiếp
        // (bộ đệm {user}_menu / _grouprole đặt trước mốc này bị bỏ qua đúng một lần; mốc rỗng = như cũ)
        private static DateTime _doiLuc = DateTime.MinValue;
        public static void LamMoi() => _doiLuc = DateTime.Now;

        // 07/12/2026 — «menu trái không ẩn được chức năng khi phân quyền»: quyền + menu FE nhớ tới 60 phút (bản dự phòng 12 giờ) mà
        // lưu ma trận phân quyền vai trò / sửa vai trò / sửa tài khoản / sửa menu không xoá → người dùng vẫn thấy mục cũ (kể cả đăng nhập lại).
        // Nay các thao tác đó gọi hàm này: bỏ bộ nhớ quyền (role, roleLT…), menu (+_bk/_luc), nhóm menu của MỌI người → trang kế tiếp đọc lại từ BE.
        private static readonly System.Text.RegularExpressions.Regex _khoaQuyen =
            new(@"_(role|menu|grouprole)(LT[0-9a-fA-F]+)?(_bk|_luc)?$", System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.CultureInvariant);
        public static void XoaNhoQuyenTatCa()
        {
            var bo = System.Runtime.Caching.MemoryCache.Default;
            foreach (var k in bo.Select(x => x.Key).ToList())
                if (_khoaQuyen.IsMatch(k)) bo.Remove(k);
        }

        public static void LuuDuPhong(string user, string loai, string? duLieu)
        {
            if (string.IsNullOrWhiteSpace(user) || string.IsNullOrWhiteSpace(duLieu)) return;
            _c.Set(user.Trim().ToLowerInvariant() + "_" + loai + "_bk", duLieu, PHUT_BK);
        }

        /// <summary>Trả chuỗi JSON menu / nhóm quyền: bộ đệm chính → nạp lại từ BE → bản dự phòng gần nhất</summary>
        public static string? Doc(string user, string loai)
        {
            var k = user.Trim().ToLowerInvariant();
            var s = _c.Get<string>(k + "_" + loai);
            if (_doiLuc != DateTime.MinValue && !string.IsNullOrWhiteSpace(s) && _c.Get<string>(k + "_" + loai + "_luc") != _doiLuc.Ticks.ToString()) s = null;   // bố cục vừa đổi
            if (!string.IsNullOrWhiteSpace(s)) return s;
            try
            {
                var info = _c.Get<string>(k + "_info");
                var token = Common.Token(info);
                if (!string.IsNullOrWhiteSpace(token))
                {
                    var tk = DocNho.Doi<MODELS.HETHONG.MODELTaiKhoan>(info!);
                    object thamSo = loai == "menu" ? new { UserId = tk?.Id } : new MODELS.GetAllRequest();
                    var url = loai == "menu" ? URL_API.TAIKHOAN_GETLISTMENU : URL_API.NHOMQUYEN_GETALL;
                    using var client = Common.TaoClient();
                    client.Timeout = TimeSpan.FromSeconds(20);
                    client.BaseAddress = new Uri(Common.CauHinh("BEUrl"));
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
                    Common.GanTenMien(client.DefaultRequestHeaders);   // 06/12/2026: menu theo CSDL của tên miền đang mở
                    var kq = client.PostAsJsonAsync(url, thamSo).GetAwaiter().GetResult();
                    if (kq.IsSuccessStatusCode)
                    {
                        var r = DocNho.DocKetQua(kq.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult());
                        if (r.Status && r.Data != null)
                        {
                            s = r.Data.ToString();
                            _c.Set(k + "_" + loai, s, 60);
                            if (_doiLuc != DateTime.MinValue) _c.Set(k + "_" + loai + "_luc", _doiLuc.Ticks.ToString(), 60 * 12);
                            LuuDuPhong(k, loai, s);
                            return s;
                        }
                    }
                }
            }
            catch { /* BE chậm / lỗi: dùng bản dự phòng */ }
            return _c.Get<string>(k + "_" + loai + "_bk");
        }
    }
}
