using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;

namespace BE.Controllers.DUAN;

// 16/12/2026 — Quyền xem SỐ TIỀN kế hoạch / dự toán của dự án (tab 04 «Kế hoạch thực hiện», đặc tả mục X «Kiểm tra quyền tại Server»).
// Trước: mọi người trong phạm vi dự án (kể cả thành viên chỉ có việc) đọc được đơn giá, thành tiền, tổng dự toán. Nay:
//   thấy số tiền   = xem được hợp đồng (toàn quyền QLDA ∨ Kế toán ∨ chức năng «Xem hợp đồng») ∨ sửa được dự án (chủ trì / quản lý dự án)
//                    ∨ người duyệt kế hoạch (fn_DUAN_KHCP_NguoiDuyet) — đều là quyền sẵn có, admin phân công
//   giá trị HĐ     = chỉ người xem được hợp đồng (chủ trì thấy dự toán nhưng không thấy giá trị hợp đồng, như tab 02)
//   người khác     = vẫn đọc tên việc, khối lượng, ngày; số tiền trả null + cờ KhongXemTien; lịch sử có số tiền thì không cho đọc
public partial class QuanLyDuAnController
{
    private const string KHONG_XEM_TIEN = "Bạn không có quyền xem số tiền dự toán của dự án này.";
    private static readonly Regex _khoaHopDong = new("^(GiaTri|GiaTriHD|GiaTriHopDong|TongGiaTri|BLT[HU]_GiaTri)$", RegexOptions.IgnoreCase | RegexOptions.Compiled);
    private static readonly Regex _khoaTien = new("Tien|Gia(?![ion])|ChiPhi|Tong|ThucTe|CamKet|ChoChi|DongKhac|KhauHao|DinhPhi|Bien|LoiNhuan|NganSach|DoanhThu|Luong(?!Dat)", RegexOptions.Compiled);
    private static readonly Regex _khongPhaiTien = new("^(KhoiLuong|SoLuong|TienDo)|Id$", RegexOptions.Compiled);

    internal static bool XemTienKeHoach(HttpContext http, Guid duAnId)
    {
        if (CanViewProjectContract(http) || SuaDuocDuAn(http, duAnId)) return true;
        try { return Convert.ToInt32(Scalar(http, "SELECT COUNT(*) FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@d) WHERE UserName = @u", ("@u", Nguoi(http)), ("@d", duAnId)) ?? 0) > 0; }
        catch { return false; }
    }

    /// <summary>Bỏ số tiền khỏi dữ liệu trả về theo quyền người gọi (không đổi dữ liệu lưu).</summary>
    private object? LocTien(object? data, Guid duAnId)
    {
        bool xemHD = CanViewProjectContract(HttpContext);
        if (xemHD || data == null) return data;
        return LocTien(data, XemTienKeHoach(HttpContext, duAnId));
    }

    private static object? LocTien(object data, bool xemTien)
    {
        var nut = data as JsonNode ?? JsonSerializer.SerializeToNode(data);
        XoaTien(nut, xemTien);
        if (!xemTien && nut is JsonObject o) o["KhongXemTien"] = true;
        return nut;
    }

    private static void XoaTien(JsonNode? nut, bool xemTien)
    {
        if (nut is JsonArray a) { foreach (var x in a) XoaTien(x, xemTien); return; }
        if (nut is not JsonObject o) return;
        foreach (var (khoa, gt) in o.ToList())
        {
            if (gt is JsonObject or JsonArray) { XoaTien(gt, xemTien); continue; }
            if (gt is not JsonValue v) continue;
            if (v.GetValueKind() == JsonValueKind.String)   // JSON lồng dạng chuỗi (ảnh chụp phiên bản)
            {
                var s = v.GetValue<string>().TrimStart();
                if (s.Length > 1 && s[0] is '[' or '{') try { var con = JsonNode.Parse(s); XoaTien(con, xemTien); o[khoa] = con!.ToJsonString(); } catch (JsonException) { }
                continue;
            }
            if (v.GetValueKind() != JsonValueKind.Number) continue;
            if (_khoaHopDong.IsMatch(khoa) || (!xemTien && _khoaTien.IsMatch(khoa) && !_khongPhaiTien.IsMatch(khoa))) o[khoa] = null;
        }
    }
}
