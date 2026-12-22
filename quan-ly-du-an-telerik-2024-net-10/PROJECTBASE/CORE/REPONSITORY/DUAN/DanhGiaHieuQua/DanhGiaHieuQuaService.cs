using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.DUAN.DanhGiaHieuQua;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.DanhGiaHieuQua
{
    /// <summary>
    /// Gọi trực tiếp các SP đánh giá (ADO, như LaiLoDuAnService) vì cần nhiều bộ kết quả trả về màn client-render.
    /// Toàn bộ quy tắc (ai được đề xuất / chốt / điều chỉnh / phúc khảo, giới hạn hệ số) nằm trong SP;
    /// service chỉ chuyển tham số và gom kết quả.
    /// </summary>
    [RegisterClassAsTransient]
    public class DanhGiaHieuQuaService : IDanhGiaHieuQuaService
    {
        private static readonly HashSet<string> _hanhDong = new(StringComparer.OrdinalIgnoreCase)
        {
            "DEXUAT_KKHO", "CHOT_KKHO", "BAOVUONG", "DIEUCHINH", "XACNHAN_TQ", "PHUCKHAO_GUI", "PHUCKHAO_RUT", "PHUCKHAO_XULY"
        };

        private readonly IEncryptDecrypt _encryptDecrypt;
        private readonly IConfiguration _config;

        public DanhGiaHieuQuaService(IEncryptDecrypt encryptDecrypt, IConfiguration config)
        {
            _encryptDecrypt = encryptDecrypt;
            _config = config;
        }

        #region ADO
        private static object Db(object? v)
        {
            if (v == null) return DBNull.Value;
            if (v is string s) return string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim();
            return v;
        }

        private List<List<Dictionary<string, object?>>> Sp(string ten, params (string Ten, object? GiaTri)[] thamSo)
        {
            var ketQua = new List<List<Dictionary<string, object?>>>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_encryptDecrypt.DecryptText(_config.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 180 };
            foreach (var (t, g) in thamSo) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader();
            do
            {
                var bo = new List<Dictionary<string, object?>>();
                while (rd.Read())
                {
                    var dong = new Dictionary<string, object?>(rd.FieldCount, StringComparer.Ordinal);
                    for (int i = 0; i < rd.FieldCount; i++) dong[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    bo.Add(dong);
                }
                ketQua.Add(bo);
            } while (rd.NextResult());
            return ketQua;
        }

        // Câu đọc có tham số (không tạo thêm đối tượng DB): danh sách người được xem — giống RS1 của sp_DG_CaNhan_GetDashboard
        private const string _sqlNguoiXem = @"
SELECT t.Id TaiKhoanId, LTRIM(ISNULL(t.HoLot,'')+' '+ISNULL(t.Ten,'')) HoTen, t.UserName,
       CAST(CASE WHEN t.Id=@iTaiKhoanId THEN 1 ELSE 0 END AS BIT) LaToi, ISNULL(c.Cap,0) Cap
FROM dbo.TAIKHOAN t
LEFT JOIN dbo.fn_DG_CapDuoi(@iTaiKhoanId) c ON c.TaiKhoanId=t.Id
WHERE ISNULL(t.IsDeleted,0)=0
  AND (t.Id=@iTaiKhoanId OR c.TaiKhoanId IS NOT NULL
       OR (@iQuanTri=1 AND ISNULL(t.IsActived,1)=1
           AND EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId=t.Id AND ISNULL(v.IsDeleted,0)=0)))
ORDER BY CASE WHEN t.Id=@iTaiKhoanId THEN 0 ELSE 1 END, ISNULL(c.Cap,9), t.Ten, t.HoLot;";

        // 11/12/2026 (chủ dự án «Lấy số từ KPI»): điểm KỲ của «Điểm hiệu quả» đọc thẳng điểm KPI đã tính (HR_DIEMTHANG,
        // cùng nguồn màn «Điểm đánh giá & KPI» + điểm tích luỹ) — không còn công thức Hhq riêng của sp_DG_Ky_Tinh (lệch KPI).
        // Hhq = Σ giờ quy đổi KPI (ChiTietJson.GioQD: giờ tự làm × hệ số độ khó + giờ duyệt chia, sàn trưởng phòng);
        // HChuan = 8 × ngày làm việc của kỳ; HS = Hhq ÷ HChuan; Diem = bình quân điểm KPI các tháng; XepLoai = tháng đó
        // (nhiều tháng: theo điểm bình quân, mốc 105/90/75/60); DiemTichLuy = Σ điểm tích luỹ. Đánh giá từng việc giữ nguyên.
        private const string _sqlKyKpi = @"
DECLARE @tu INT = YEAR(@iTuNgay)*100+MONTH(@iTuNgay), @den INT = YEAR(@iDenNgay)*100+MONTH(@iDenNgay);
DECLARE @HChuan FLOAT = 8.0 * dbo.fn_DG_SoNgayLamViec(DATEADD(DAY,-1,@iTuNgay), @iDenNgay);
SELECT x.TaiKhoanId, x.HoTen, x.UserName, 'KPI' NhomTinh, x.SoThang, x.SoThangChot, x.SoViec,
       CAST(ROUND(x.GioQD,2) AS FLOAT) Hhq, CAST(ROUND(x.GioGoc,2) AS FLOAT) GioGoc, @HChuan HChuan,
       CAST(CASE WHEN @HChuan>0 THEN x.GioQD/@HChuan END AS DECIMAL(6,3)) HS,
       CAST(ROUND(x.Diem,1) AS FLOAT) Diem, CAST(ROUND(x.DiemTichLuy,2) AS FLOAT) DiemTichLuy,
       CASE WHEN x.SoThang=1 THEN x.XepLoai1
            WHEN x.Diem>=105 THEN 'A' WHEN x.Diem>=90 THEN 'B' WHEN x.Diem>=75 THEN 'C' WHEN x.Diem>=60 THEN 'D' ELSE 'F' END XepLoai
FROM (
    SELECT d.TaiKhoanId, LTRIM(ISNULL(t.HoLot,'')+' '+ISNULL(t.Ten,'')) HoTen, t.UserName,
           COUNT(*) SoThang, SUM(CASE WHEN d.TrangThai>=2 THEN 1 ELSE 0 END) SoThangChot, SUM(ISNULL(d.SoViecHT,0)) SoViec,
           SUM(COALESCE(TRY_CAST(JSON_VALUE(d.ChiTietJson,'$.GioQD') AS FLOAT), CAST(d.GioCong AS FLOAT), 0)) GioQD,
           SUM(COALESCE(TRY_CAST(JSON_VALUE(d.ChiTietJson,'$.GioGoc') AS FLOAT), CAST(d.GioCong AS FLOAT), 0)) GioGoc,
           AVG(CAST(d.Diem AS FLOAT)) Diem, SUM(CAST(ISNULL(d.DiemTichLuy,0) AS FLOAT)) DiemTichLuy, MAX(d.XepLoai) XepLoai1
    FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN t ON t.Id=d.TaiKhoanId
    WHERE d.Nam*100+d.Thang BETWEEN @tu AND @den AND (@iTaiKhoanId IS NULL OR d.TaiKhoanId=@iTaiKhoanId)
    GROUP BY d.TaiKhoanId, t.HoLot, t.Ten, t.UserName) x;";

        private List<Dictionary<string, object?>> Doc(string sql, params (string Ten, object? GiaTri)[] thamSo)
        {
            var bo = new List<Dictionary<string, object?>>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_encryptDecrypt.DecryptText(_config.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(sql, cn) { CommandType = CommandType.Text, CommandTimeout = 60 };
            foreach (var (t, g) in thamSo) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader();
            while (rd.Read())
            {
                var dong = new Dictionary<string, object?>(rd.FieldCount, StringComparer.Ordinal);
                for (int i = 0; i < rd.FieldCount; i++) dong[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                bo.Add(dong);
            }
            return bo;
        }

        private static BaseResponse<object> Ok(object data) => new BaseResponse<object> { Data = data };
        private static BaseResponse<object> Loi(Exception ex) => new BaseResponse<object> { Error = true, Message = ex.Message };
        private static void CanCo(bool dieuKien, string thongBao) { if (!dieuKien) throw new Exception(thongBao); }

        private static object ChiTietTuBo(List<List<Dictionary<string, object?>>> bo) => new
        {
            ThongTin = bo.ElementAtOrDefault(0)?.FirstOrDefault(),
            PhucKhao = bo.ElementAtOrDefault(1) ?? new()
        };
        #endregion

        public BaseResponse<object> ChiTiet(DanhGiaHieuQuaRequest r, Guid taiKhoanId, bool quanTri)
        {
            try
            {
                CanCo(r.CongViecId.HasValue, "Thiếu công việc.");
                return Ok(ChiTietTuBo(Sp("sp_DG_CongViec_ChiTiet",
                    ("@iCongViecId", r.CongViecId), ("@iTaiKhoanId", taiKhoanId), ("@iQuanTri", quanTri))));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(DanhGiaHieuQuaRequest r, Guid taiKhoanId, string userName, bool quanTri)
        {
            try
            {
                CanCo(r.CongViecId.HasValue, "Thiếu công việc.");
                CanCo(!string.IsNullOrWhiteSpace(r.HanhDong) && _hanhDong.Contains(r.HanhDong!), "Thao tác không hợp lệ.");
                CanCo(r.NoiDung == null || r.NoiDung.Length <= 2000, "Nội dung tối đa 2000 ký tự.");
                return Ok(ChiTietTuBo(Sp("sp_DG_CongViec_Luu",
                    ("@iCongViecId", r.CongViecId), ("@iTaiKhoanId", taiKhoanId), ("@iUserName", userName), ("@iQuanTri", quanTri),
                    ("@iHanhDong", r.HanhDong!.ToUpperInvariant()), ("@iGiaTri", r.GiaTri), ("@iKKho", r.KKho), ("@iDieuChinh", r.DieuChinh),
                    ("@iNoiDung", r.NoiDung), ("@iPhucKhaoId", r.PhucKhaoId))));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> CaNhan(DanhGiaHieuQuaRequest r, Guid taiKhoanId, bool quanTri)
        {
            try
            {
                CanCo(r.TuNgay.HasValue && r.DenNgay.HasValue && r.TuNgay <= r.DenNgay, "Chọn kỳ đánh giá.");
                CanCo((r.DenNgay!.Value - r.TuNgay!.Value).TotalDays <= 366, "Kỳ đánh giá tối đa 1 năm.");
                var xem = r.XemTaiKhoanId ?? taiKhoanId;
                // SP tự kiểm quyền xem (mình / cấp dưới / quản trị) — lỗi thì dừng trước khi tính kỳ
                var bo = Sp("sp_DG_CaNhan_GetDashboard", ("@iTaiKhoanId", taiKhoanId), ("@iXemTaiKhoanId", xem),
                    ("@iTuNgay", r.TuNgay!.Value.Date), ("@iDenNgay", r.DenNgay!.Value.Date), ("@iQuanTri", quanTri));
                var ky = Doc(_sqlKyKpi, ("@iTuNgay", r.TuNgay!.Value.Date), ("@iDenNgay", r.DenNgay!.Value.Date), ("@iTaiKhoanId", xem));
                return Ok(new
                {
                    XemTaiKhoanId = xem,
                    NguoiXem = bo.ElementAtOrDefault(0) ?? new(),
                    CongViec = bo.ElementAtOrDefault(1) ?? new(),
                    DangLam = bo.ElementAtOrDefault(2) ?? new(),
                    PhucKhaoCho = bo.ElementAtOrDefault(3) ?? new(),
                    Ky = ky.FirstOrDefault()
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>
        /// Tổng hợp nhóm: điểm kỳ (= điểm KPI HR_DIEMTHANG, _sqlKyKpi) của mọi người mình được xem
        /// — bản thân + cấp dưới trong chuỗi quản lý; quản trị xem mọi người có việc.
        /// </summary>
        public BaseResponse<object> Nhom(DanhGiaHieuQuaRequest r, Guid taiKhoanId, bool quanTri)
        {
            try
            {
                CanCo(r.TuNgay.HasValue && r.DenNgay.HasValue && r.TuNgay <= r.DenNgay, "Chọn kỳ đánh giá.");
                CanCo((r.DenNgay!.Value - r.TuNgay!.Value).TotalDays <= 366, "Kỳ đánh giá tối đa 1 năm.");
                var nguoi = Doc(_sqlNguoiXem, ("@iTaiKhoanId", taiKhoanId), ("@iQuanTri", quanTri));
                var duocXem = new Dictionary<Guid, Dictionary<string, object?>>();
                foreach (var n in nguoi) if (n["TaiKhoanId"] is Guid g) duocXem[g] = n;
                var ky = duocXem.Count <= 1 ? new List<Dictionary<string, object?>>()
                    : Doc(_sqlKyKpi, ("@iTuNgay", r.TuNgay!.Value.Date), ("@iDenNgay", r.DenNgay!.Value.Date), ("@iTaiKhoanId", null));
                var dong = new List<Dictionary<string, object?>>();
                foreach (var k in ky)
                {
                    if (k.GetValueOrDefault("TaiKhoanId") is not Guid g || !duocXem.TryGetValue(g, out var n)) continue;
                    k["LaToi"] = n["LaToi"];
                    k["Cap"] = n["Cap"];
                    dong.Add(k);
                }
                return Ok(new { NguoiXem = nguoi, Ky = dong });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
