namespace MODELS.DUAN.HOSODUAN.Dtos;
public class MODELHoSoDuAn : MODELBase
{
    public Guid Id { get; set; }
    public Guid DuAnId { get; set; }
    public string? DuAn { get; set; } = string.Empty;
    public Guid LoaiHoSoId { get; set; }
    public string? LoaiHoSo { get; set; } = string.Empty;
}

/// <summary>Hồ sơ của một dự án: loại hồ sơ, giấy tờ theo mẫu, tệp đã nộp</summary>
public class MODELHoSoCuaDuAn
{
    public Guid DuAnId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public string MaLoai { get; set; } = "CHUNG";
    public bool Sua { get; set; }
    public bool SuaMau { get; set; }
    public List<MODELHoSoNhom> Nhom { get; set; } = new();
    /// <summary>Hồ sơ mẫu chưa dùng trong dự án</summary>
    public List<MODELHoSoMauGon> Mau { get; set; } = new();
    /// <summary>Bộ gợi ý theo loại hợp đồng, tên các hồ sơ</summary>
    public List<string> GoiY { get; set; } = new();
}

public class MODELHoSoNhom
{
    public Guid Id { get; set; }
    public Guid LoaiHoSoId { get; set; }
    public string Ten { get; set; } = "";
    public List<MODELHoSoMuc> Muc { get; set; } = new();
}

public class MODELHoSoMuc
{
    /// <summary>Guid rỗng là giấy tờ khác, không theo mẫu</summary>
    public Guid BieuMauId { get; set; }
    public string Ten { get; set; } = "";
    public string? TenTepMau { get; set; }
    public string? UrlMau { get; set; }
    public List<MODELHoSoTep> Tep { get; set; } = new();
}

public class MODELHoSoTep
{
    public Guid Id { get; set; }
    public string TenFile { get; set; } = "";
    public string TenMoRong { get; set; } = "";
    public double DoLon { get; set; }
    public string Url { get; set; } = "";
    public string? GhiChu { get; set; }
}

public class MODELHoSoMauGon
{
    public Guid LoaiHoSoId { get; set; }
    public string Ten { get; set; } = "";
    public int SoGiayTo { get; set; }
}

public class ApDungHoSoRequest
{
    public List<Guid> DuAnIds { get; set; } = new();
    public List<Guid> LoaiHoSoIds { get; set; } = new();
    /// <summary>Dùng bộ hồ sơ theo loại hợp đồng của từng dự án, mẫu nào chưa có thì tạo</summary>
    public bool TheoLoai { get; set; }
}

public class LuuTepHoSoRequest
{
    public Guid HoSoId { get; set; }
    public Guid BieuMauId { get; set; }
    public string? GhiChu { get; set; }
    public string FolderUpload { get; set; } = "";
}

/// <summary>Tình trạng hồ sơ của mọi dự án</summary>
public class MODELHoSoTongHop
{
    public bool Sua { get; set; }
    public List<MODELHoSoDong> DuAn { get; set; } = new();
    public List<MODELHoSoMauGon> Mau { get; set; } = new();
}

public class MODELHoSoDong
{
    public Guid DuAnId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public string? ChuDauTu { get; set; }
    public string Loai { get; set; } = "";
    public int SoLoai { get; set; }
    public int SoGiayTo { get; set; }
    public int DaCo { get; set; }
    public int SoTep { get; set; }
    /// <summary>CHUA, THIEU, DU</summary>
    public string TrangThai { get; set; } = "CHUA";
    public List<string> Thieu { get; set; } = new();
}

/// <summary>Đếm tệp của nhiều dòng cùng lúc</summary>
public class DemTepRequest
{
    public string Loai { get; set; } = "";
    public List<Guid> Ids { get; set; } = new();
}

public class MODELTepTatCa
{
    public Guid? DuAnId { get; set; }
    public Guid? CongViecId { get; set; }
    public string? Ten { get; set; }
    public List<MODELTepMuc> Tep { get; set; } = new();
    /// <summary>Nguồn chưa đọc được</summary>
    public List<string> ChuaDoc { get; set; } = new();
    /// <summary>05/12/2026: máy chủ đã bật gắn tệp vào nhiều đối tượng (phase33)</summary>
    public bool CoGan { get; set; }
    /// <summary>Người xem là CEO hoặc được CEO uỷ quyền hồ sơ dùng chung (xem toàn bộ, xoá, thùng rác)</summary>
    public bool DacQuyen { get; set; }
    /// <summary>05/12/2026: người xem được chia sẻ tệp cho người dùng / phòng ban (CEO, người được uỷ quyền, hoặc được CEO cho phép — HOSO_UYQUYEN.ChiaSe)</summary>
    public bool ChoChiaSe { get; set; }
}

public class MODELTepMuc
{
    public Guid Id { get; set; }
    public string Ten { get; set; } = "";
    public string MoRong { get; set; } = "";
    public double DoLon { get; set; }
    public string Url { get; set; } = "";
    /// <summary>VIEC, LOI, NOIDUNG, TRAODOI, YEUCAU, HOSO, VANBAN, CHIPHI, PHIEUCHI, PHIEUTHU, TAMUNG, TTTAMUNG, DENGHI, DEXUAT, CCCD, CHAMCONG, BAOCAO, CHUNGTU, TAISAN, BIEUMAU, THONGBAO</summary>
    public string Nguon { get; set; } = "";
    public string? Thuoc { get; set; }
    public Guid? ViecId { get; set; }
    public DateTime? Ngay { get; set; }
    public string? Nguoi { get; set; }
    /// <summary>Tệp còn trên máy chủ</summary>
    public bool Con { get; set; } = true;
    // 05/12/2026 — Hồ sơ chung › «Tất cả tệp»: bản ghi gốc để mở thẳng chức năng (popup Xem) + dự án của tệp
    public Guid? DoiTuongId { get; set; }
    public Guid? DuAnId { get; set; }
    public string? TenDuAn { get; set; }
    /// <summary>Nơi phục vụ tệp: null = máy chủ BE (Files/...), "FE" = FE wwwroot (vd /uploads/cccd), "DB" = nội dung trong DB (tải qua /QuanLyDuAn/TepDb), "LINK" = liên kết ngoài (Google Drive)</summary>
    public string? Goc { get; set; }
    /// <summary>Màn gốc để mở khi tệp không có popup Xem riêng (nguồn lưu trong DB / Drive)</summary>
    public string? MoUrl { get; set; }
    /// <summary>Dòng liên kết HT_HOSO_LIENKET (tệp được gắn từ đối tượng khác) — có thì hiện «Bỏ gắn»</summary>
    public Guid? LienKetId { get; set; }
    /// <summary>Các đối tượng tệp đang được gắn thêm (toàn hệ thống) / đối tượng được gắn (tệp liên kết)</summary>
    public string? GanVao { get; set; }
    /// <summary>Tài khoản sở hữu tệp (người tạo, UserName) — để lọc quyền xem hồ sơ dùng chung</summary>
    public string? ChuSoHuu { get; set; }
    /// <summary>05/12/2026: tệp được chia sẻ cho tôi — ai chia sẻ (họ tên) + «đến hết dd/MM/yyyy» nếu có hạn</summary>
    public string? ChiaSeBoi { get; set; }
    /// <summary>06/12/2026: lúc tệp được chia sẻ cho tôi (lượt gần nhất) — FE đánh dấu «Mới» so với lần xem «Được chia sẻ» trước</summary>
    public DateTime? ChiaSeLuc { get; set; }
    /// <summary>06/12/2026: lúc tôi mở xem / tải tệp được chia sẻ gần nhất (null = chưa mở) — nhãn «Mới» trên Hồ sơ dùng chung</summary>
    public DateTime? DaXemLuc { get; set; }
    /// <summary>Tệp đang ở thùng rác hồ sơ (LienKetId = dòng xoá để phục hồi)</summary>
    public bool DaXoa { get; set; }
    /// <summary>05/12/2026 — hồ sơ mẫu: MAU_DUAN / MAU_LOAIDA / MAU_GIAIDOAN; nhóm hiển thị (vd «Bước: Khảo sát»); bước hiện tại của dự án</summary>
    public string? MauLoai { get; set; }
    public string? MauNhom { get; set; }
    public bool MauHienTai { get; set; }
    /// <summary>05/12/2026: tệp mẫu đã được «Dùng mẫu» (gắn) vào công việc / dự án đang xem</summary>
    public bool MauDaDung { get; set; }
    /// <summary>05/12/2026: «Dùng mẫu» được (gắn vào công việc / dự án đang xem): tệp đặt làm mẫu; biểu mẫu nghiệp vụ khi view có nguồn BIEUMAU (phase33b)</summary>
    public bool MauDung { get; set; }
    /// <summary>05/12/2026: biểu mẫu nghiệp vụ — phiên bản hiện tại (phase33c; 1 = chưa thay lần nào)</summary>
    public int MauPhienBan { get; set; }
    /// <summary>05/12/2026: chỉ được XEM — người xem thấy tệp nhờ chia sẻ «không cho sao chép» (phase33d) → ẩn tải về / in</summary>
    public bool KhongSaoChep { get; set; }
}

public class TepTatCaRequest
{
    public Guid? DuAnId { get; set; }
    public Guid? CongViecId { get; set; }
    /// <summary>05/12/2026: true = mọi tệp toàn hệ thống (Hồ sơ chung › Tất cả tệp), mỗi nguồn vẫn theo quyền xem màn gốc</summary>
    public bool ToanBo { get; set; }
    /// <summary>14/12/2026: Kho hồ sơ dự án «Tất cả dự án» — gộp tệp mọi dự án như xem lần lượt từng dự án (chỉ tệp gắn dự án), không áp bộ lọc riêng tư của Hồ sơ chung</summary>
    public bool KhoDuAn { get; set; }
    /// <summary>Thùng rác hồ sơ (chỉ CEO / người được uỷ quyền)</summary>
    public bool DaXoa { get; set; }
    /// <summary>05/12/2026: hồ sơ mẫu (theo dự án / loại dự án / bước dự án); DuAnId null = mọi mẫu</summary>
    public bool Mau { get; set; }
}

/// <summary>05/12/2026 — tải tệp lưu trong DB: Nguon = KHO | KTDK | QDNS | CHITRA</summary>
/// <summary>05/12/2026 — phase33e: loại bổ sung của dự án (ngoài loại chính LoaiDuAnId)</summary>
public class DuAnLoaiRequest
{
    public Guid DuAnId { get; set; }
    public List<Guid>? Loai { get; set; }
}
public class TepDbRequest
{
    public string? Nguon { get; set; }
    public Guid Id { get; set; }
    /// <summary>05/12/2026: true = tải về (bị chặn nếu chỉ được xem qua chia sẻ «không cho sao chép»)</summary>
    public bool Tai { get; set; }
}

/// <summary>05/12/2026 — gắn tệp (Nguon theo sbTep + Id dòng tệp) vào nhiều đối tượng (Loai theo sp_HT_HoSoChung_TimDoiTuong)</summary>
public class TepGanRequest
{
    public List<TepGanTep> Tep { get; set; } = new();
    public List<TepGanDoiTuong> DoiTuong { get; set; } = new();
    public string? GhiChu { get; set; }
    /// <summary>05/12/2026: thời hạn chia sẻ (chỉ cho người dùng / phòng ban) — còn thấy đến hết ngày này; null = vĩnh viễn (phase33d)</summary>
    public DateTime? HetHan { get; set; }
    /// <summary>05/12/2026: chia sẻ có cho tải về / sao chép không (mặc định cho) — chỉ cho người dùng / phòng ban (phase33d)</summary>
    public bool ChoSaoChep { get; set; } = true;
}
public class TepGanTep { public string? Nguon { get; set; } public Guid Id { get; set; } public string? Ten { get; set; }
    /// <summary>06/12/2026: xoá vĩnh viễn từ Thùng rác — Id dòng HT_HOSO_LIENKET (xoá mềm) hoặc HT_TEP_DAXOA (tệp xoá hẳn ở màn cũ)</summary>
    public Guid? LienKetId { get; set; } }
public class TepGanDoiTuong { public string? Loai { get; set; } public Guid Id { get; set; } public string? Ten { get; set; } public Guid? DuAnId { get; set; } }
public class TepTimDoiTuongRequest { public string? Loai { get; set; } public string? TuKhoa { get; set; } }
