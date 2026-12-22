using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;

namespace REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH
{
    /// <summary>
    /// 14/12/2026 — luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán
    /// (Lập → Trưởng phòng → Kế toán kiểm tra → CEO duyệt chi), dùng chung cho 3 service phiếu tài chính.
    /// Thứ tự bước = Level trong «Quy trình xử lý phiếu tài chính»; người chính của bước = cờ IsDefaultTruongPhong
    /// (màn quy trình gọi «Người chính»), rồi người thêm vào trước. Không viết cứng tên tài khoản.
    /// </summary>
    public static class DuyetPhieuBuoc
    {
        /// <summary>Chức năng SYS_MENU «Tài chính · Duyệt thay phiếu tạm ứng / thanh toán (mọi bước)» — admin bật / tắt ở /VaiTro.</summary>
        public const string MA_DUYET_THAY = "taichinh_duyetthayphieucontroller";

        public static bool CoDuyetThay(HttpContext? http)
            => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(http, MA_DUYET_THAY);

        /// <summary>14/12/2026 chiều (chủ dự án: «phiếu đến ceo, uỷ quyền cho hienltt duyệt luôn») — <paramref name="userId"/> đang được
        /// người giữ phiếu uỷ quyền (Uỷ quyền tài khoản, còn hiệu lực, toàn bộ hoặc có Duyệt màn của loại phiếu) → duyệt / trả lại / từ chối
        /// ngay, không cần «làm thay». Nguồn dbo.fn_TC_UyQuyenDuyet (dùng chung với «Chờ tôi duyệt» + thông báo). Lỗi đọc → không.</summary>
        public static bool DuocUyQuyen(IUnitOfWork uow, Guid? nguoiGiuId, Guid userId, string loai)
        {
            if (nguoiGiuId == null || nguoiGiuId == Guid.Empty || nguoiGiuId == userId) return false;
            try
            {
                var ctx = ((IUnitOfWork<QUANLYDUAN_2024Context>)uow).Context;
                var cn = ctx.Database.GetDbConnection();
                var tuMo = cn.State != System.Data.ConnectionState.Open;
                if (tuMo) ctx.Database.OpenConnection();
                try
                {
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = "SELECT CASE WHEN OBJECT_ID('dbo.fn_TC_UyQuyenDuyet') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(@g, @l) WHERE UserId = @u) THEN 1 ELSE 0 END";
                    var tx = ctx.Database.CurrentTransaction;
                    if (tx != null) cmd.Transaction = Microsoft.EntityFrameworkCore.Storage.DbContextTransactionExtensions.GetDbTransaction(tx);
                    void Them(string ten, object v) { var p = cmd.CreateParameter(); p.ParameterName = ten; p.Value = v; cmd.Parameters.Add(p); }
                    Them("@g", nguoiGiuId.Value); Them("@u", userId); Them("@l", loai);
                    return Convert.ToInt32(cmd.ExecuteScalar()) == 1;
                }
                finally { if (tuMo) ctx.Database.CloseConnection(); }
            }
            catch { return false; }
        }

        /// <summary>Chạy một câu SQL vô hướng trên kết nối EF (dùng chung giao dịch đang mở nếu có). Lỗi → null.</summary>
        private static object? VoHuong(IUnitOfWork uow, string sql, params (string Ten, object Gt)[] ts)
        {
            try
            {
                var ctx = ((IUnitOfWork<QUANLYDUAN_2024Context>)uow).Context;
                var cn = ctx.Database.GetDbConnection();
                var tuMo = cn.State != System.Data.ConnectionState.Open;
                if (tuMo) ctx.Database.OpenConnection();
                try
                {
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = sql;
                    var tx = ctx.Database.CurrentTransaction;
                    if (tx != null) cmd.Transaction = Microsoft.EntityFrameworkCore.Storage.DbContextTransactionExtensions.GetDbTransaction(tx);
                    foreach (var (ten, gt) in ts) { var p = cmd.CreateParameter(); p.ParameterName = ten; p.Value = gt; cmd.Parameters.Add(p); }
                    var v = cmd.ExecuteScalar();
                    return v == DBNull.Value ? null : v;
                }
                finally { if (tuMo) ctx.Database.CloseConnection(); }
            }
            catch { return null; }
        }

        /// <summary>14/12/2026 trưa (chủ dự án «Duyệt theo hạn mức số tiền, mặc định cho đi mọi phiếu») — phiếu đang chờ bước CEO duyệt chi
        /// mà số tiền dưới hạn mức của loại phiếu (TC_DUYET_HANMUC, admin / ceo đặt ở bàn duyệt) → trả hạn mức; không có hạn mức / đủ tiền → null.
        /// Nguồn dbo.fn_TC_HanMuc_BoQua (DOCUMENTS/TaiChinh/tc_duyetphieu_nangcap_14-12.sql). Chưa có hàm trên CSDL → null (đi đủ bước như cũ).</summary>
        public static decimal? HanMucBoQua(IUnitOfWork uow, string loai, Guid phieuId)
        {
            var v = VoHuong(uow, "SELECT CASE WHEN OBJECT_ID('dbo.fn_TC_HanMuc_BoQua') IS NULL THEN NULL ELSE (SELECT TOP 1 TuSoTien FROM dbo.fn_TC_HanMuc_BoQua(@l, @i)) END",
                ("@l", loai), ("@i", phieuId));
            return v == null ? null : Convert.ToDecimal(v);
        }

        /// <summary>14/12/2026 chiều — «duyệt liền bước»: người vừa duyệt lại là người giữ bước kế tiếp (chính họ hoặc được uỷ quyền) thì duyệt luôn.
        /// Bật / tắt ở Cấu hình chung › Duyệt phiếu tài chính (TC_DUYET_NHAC.DuyetLienTiep, thiếu = bật). «Duyệt thay» của admin KHÔNG duyệt liền.</summary>
        public static bool DuyetLienTiepBat(IUnitOfWork uow)
        {
            var v = VoHuong(uow, "SELECT TOP 1 JSON_VALUE(GiaTri, '$.DuyetLienTiep') FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_DUYET_NHAC'");
            return !string.Equals(Convert.ToString(v), "false", StringComparison.OrdinalIgnoreCase);
        }

        /// <summary>Ghi nhật ký «bỏ qua bước CEO theo hạn mức» sau khi đã ghi người duyệt cuối vào ô CEO (sp_TC_DuyetPhieu_Them hanmuc-ghi).</summary>
        public static void GhiHanMuc(IUnitOfWork uow, string loai, Guid phieuId, string? userName)
            => VoHuong(uow, "IF OBJECT_ID('dbo.sp_TC_DuyetPhieu_Them') IS NOT NULL EXEC dbo.sp_TC_DuyetPhieu_Them @iLenh = 'hanmuc-ghi', @iUser = @u, @iLoai = @l, @iId = @i",
                ("@u", userName ?? ""), ("@l", loai), ("@i", phieuId));

        /// <summary>Thành viên theo thứ tự ưu tiên: người chính trước, rồi người được thêm trước.</summary>
        public static IEnumerable<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> ThuTu(IEnumerable<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> tv)
            => tv.OrderByDescending(x => x.IsDefaultTruongPhong).ThenBy(x => x.NgayTao).ThenBy(x => x.Id);

        /// <summary>Thành viên chính trong một nhóm (cùng bước).</summary>
        public static TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum ThanhVienChinh(IEnumerable<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> tv)
            => ThuTu(tv).First();

        /// <summary>
        /// Người nhận ở bước tiếp theo (thay chọn ngẫu nhiên): người chính còn hoạt động; bỏ qua chính người lập phiếu
        /// khi bước còn người khác (không tự duyệt phiếu của mình).
        /// </summary>
        public static TAIKHOAN NguoiChinh(List<TAIKHOAN> ds, IEnumerable<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> tv, string? nguoiLap)
        {
            var theoThuTu = ThuTu(tv).Select(t => ds.FirstOrDefault(a => a.Id == t.UserId && a.IsActived))
                                     .Where(a => a != null).Select(a => a!).Distinct().ToList();
            if (theoThuTu.Count == 0) theoThuTu = ds;
            var khacNguoiLap = theoThuTu.Where(a => !string.Equals(a.UserName, nguoiLap, StringComparison.OrdinalIgnoreCase)).ToList();
            return (khacNguoiLap.Count > 0 ? khacNguoiLap : theoThuTu).First();
        }

        /// <summary>Vai trò đầu tiên chưa duyệt theo thứ tự Level của quy trình (thay thứ tự cứng TP → CEO → Kế toán).</summary>
        public static int? VaiTroChuaDuyet(IEnumerable<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> tv, Guid? truongPhongId, Guid? keToanId, Guid? tongGiamDocId)
        {
            static bool Co(Guid? g) => g.HasValue && g.Value != Guid.Empty;
            var thuTu = tv.Where(x => x.VaiTroId >= 1 && x.VaiTroId <= 3)
                          .GroupBy(x => x.VaiTroId).OrderBy(g => g.Min(x => x.Level)).Select(g => g.Key).ToList();
            foreach (var vt in thuTu)
            {
                if (vt == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong && !Co(truongPhongId)) return vt;
                if (vt == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.KeToan && !Co(keToanId)) return vt;
                if (vt == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO && !Co(tongGiamDocId)) return vt;
            }
            return null;
        }

        /// <summary>Vai trò của bước (Level) đang chờ trên phiếu — dùng khi duyệt thay.</summary>
        public static int? VaiTroTaiLevel(IUnitOfWork uow, int loaiPhieu, int level)
        {
            var qt = uow.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                .GetAll(x => x.LoaiPhieuTaiChinhId == loaiPhieu && x.IsActived && !x.IsDeleted).FirstOrDefault();
            if (qt == null) return null;
            return uow.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                .GetAll(x => x.QuyTrinhId == qt.Id && x.Level == level && !x.IsDeleted)
                .OrderBy(x => x.VaiTroId).Select(x => (int?)x.VaiTroId).FirstOrDefault();
        }
    }
}
