using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DUAN.DICHVU;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DUAN.DICHVU
{
    // Giai đoạn 2 (30/11/2026): Heatmap nguồn lực · Helpdesk SLA · Thuê bao MRR/ARR (SP trong DOCUMENTS/DuAn/phase10_giaidoan2_*.sql)
    public interface IDichVuService
    {
        BaseResponse<List<MODELHeatmapO>> Heatmap(HeatmapRequest r);
        BaseResponse<List<MODELHelpdeskDongKH>> Helpdesk(HelpdeskRequest r);
        BaseResponse<MODELSoDong> HelpdeskPhanHoi(Guid id);
        BaseResponse<List<MODELThueBaoDong>> ThueBao(ThueBaoRequest r);
        BaseResponse<object> TaoCongViec(TaoCongViecTuYeuCauRequest r);
        BaseResponse<List<MODELGoiGio>> GoiGio(GoiGioRequest r);
    }

    [RegisterClassAsTransient]
    public class DichVuService : IDichVuService
    {
        private readonly IUnitOfWork _uow;
        private readonly IHttpContextAccessor _ctx;
        public DichVuService(IUnitOfWork uow, IHttpContextAccessor ctx) { _uow = uow; _ctx = ctx; }
        private static object Db(object? v) => v ?? DBNull.Value;

        public BaseResponse<List<MODELHeatmapO>> Heatmap(HeatmapRequest r)
        {
            var res = new BaseResponse<List<MODELHeatmapO>>();
            try
            {
                var p = new[] { new SqlParameter("@iTuNgay", r.TuNgay == default ? DateTime.Today : r.TuNgay.Date), new SqlParameter("@iSoTuan", Math.Clamp(r.SoTuan, 1, 26)),
                                new SqlParameter("@iPhongBanId", Db(r.PhongBanId)), new SqlParameter("@iDuAnId", Db(r.DuAnId)),
                                new SqlParameter("@iKyNangId", Db(r.KyNangId)), new SqlParameter("@iCapToiThieu", Db(r.CapToiThieu)) };
                res.Data = _uow.GetRepository<MODELHeatmapO>().ExcuteStoredProcedure("sp_DUAN_NGUONLUC_Heatmap", p).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<List<MODELHelpdeskDongKH>> Helpdesk(HelpdeskRequest r)
        {
            var res = new BaseResponse<List<MODELHelpdeskDongKH>>();
            try
            {
                var p = new[] { new SqlParameter("@iTuNgay", Db(r.TuNgay)), new SqlParameter("@iDenNgay", Db(r.DenNgay)), new SqlParameter("@iDuAnId", Db(r.DuAnId)) };
                var ds = _uow.GetRepository<MODELHelpdeskDong>().ExcuteStoredProcedure("sp_DUAN_HELPDESK_GetList", p).ToList();
                // Phase 21: khách hàng của yêu cầu = khách (DM_CHUDAUTU) của dự án
                var daIds = ds.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var daKh = daIds.Count == 0 ? new Dictionary<Guid, Guid?>() : _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.ChuDauTuId);
                var khIds = daKh.Values.Where(v => v.HasValue).Select(v => v!.Value).Distinct().ToList();
                var tenKh = khIds.Count == 0 ? new Dictionary<Guid, string>() : _uow.GetRepository<DM_CHUDAUTU>().GetAll(x => khIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
                var opt = new System.Text.Json.JsonSerializerOptions();
                res.Data = ds.Select(x =>
                {
                    var y = System.Text.Json.JsonSerializer.Deserialize<MODELHelpdeskDongKH>(System.Text.Json.JsonSerializer.Serialize(x, opt), opt)!;
                    if (x.DuAnId.HasValue && daKh.TryGetValue(x.DuAnId.Value, out var k) && k.HasValue) { y.ChuDauTuId = k; y.KhachHang = tenKh.TryGetValue(k.Value, out var t) ? t : null; }
                    return y;
                }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<MODELSoDong> HelpdeskPhanHoi(Guid id)
        {
            var res = new BaseResponse<MODELSoDong>();
            try
            {
                var u = _ctx.HttpContext?.User?.Identity?.Name;
                var me = _uow.GetRepository<TAIKHOAN>().Find(x => x.UserName == u && !x.IsDeleted) ?? throw new Exception("Không xác định được tài khoản.");
                var p = new[] { new SqlParameter("@iId", id), new SqlParameter("@iUserNameId", me.Id) };
                res.Data = _uow.GetRepository<MODELSoDong>().ExcuteStoredProcedure("sp_DUAN_HELPDESK_PhanHoi", p).FirstOrDefault() ?? new MODELSoDong();
                if (res.Data.SoDong == 0) throw new Exception("Không tìm thấy yêu cầu.");
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<List<MODELThueBaoDong>> ThueBao(ThueBaoRequest r)
        {
            var res = new BaseResponse<List<MODELThueBaoDong>>();
            try
            {
                var p = new[] { new SqlParameter("@iDenThang", Db(r.DenThang)) };
                res.Data = _uow.GetRepository<MODELThueBaoDong>().ExcuteStoredProcedure("sp_DUAN_THUEBAO_TongHop", p).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    
        // Phase 11: yêu cầu hỗ trợ → công việc (YeuCauId) để giao việc, bấm giờ, trừ gói giờ. Gọi lại → trả công việc đã có.
        public BaseResponse<object> TaoCongViec(TaoCongViecTuYeuCauRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var u = _ctx.HttpContext?.User?.Identity?.Name ?? "";
                var me = _uow.GetRepository<TAIKHOAN>().Find(x => x.UserName == u && !x.IsDeleted) ?? throw new Exception("Không xác định được tài khoản.");
                var ry = _uow.GetRepository<DUAN_NOIDUNGYEUCAU>();
                var y = ry.Find(x => x.Id == r.YeuCauId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy yêu cầu.");
                var rcv = _uow.GetRepository<DUAN_QUANLYCONGVIEC>();
                var co = rcv.Find(x => x.YeuCauId == y.Id && !x.IsDeleted);
                if (co != null) { res.Data = new { co.Id, co.TenCongViec, DaCo = true }; return res; }
                if (r.GioCongDuKien.HasValue && (r.GioCongDuKien < 0 || r.GioCongDuKien > 1000)) throw new Exception("Giờ dự kiến không hợp lệ.");
                var ut = _uow.GetRepository<SYS_DOUUTIENNOIDUNGYEUCAU>().Find(x => x.Id == y.DoUuTienId);
                var nguoi = r.NguoiThucHienId ?? y.NguoiXuLyId;
                var noiDung = (y.NoiDung ?? "").Trim();
                var cv = new DUAN_QUANLYCONGVIEC
                {
                    Id = Guid.NewGuid(), TenCongViec = "[Hỗ trợ] " + (noiDung.Length > 300 ? noiDung.Substring(0, 300) + "…" : noiDung), DuAnId = y.DuAnId,
                    NguoiThucHienId = nguoi, AssignTo = nguoi, NguoiKiemTraId = me.Id, TrangThaiId = nguoi.HasValue ? 2 : 1,
                    DuKienTuNgay = DateTime.Now, DuKienDenNgay = r.DenNgay ?? y.NgayYeuCau.AddHours(24), GioCongDuKien = r.GioCongDuKien,
                    GhiChu = "Sinh từ yêu cầu hỗ trợ" + (string.IsNullOrWhiteSpace(y.PhanHe) ? "" : " — " + y.PhanHe), YeuCauId = y.Id,
                    NgayTao = DateTime.Now, NguoiTao = u, IsActived = true, IsDeleted = false, IsXacNhan = false
                };
                rcv.Add(cv);
                // tiếp nhận yêu cầu nếu chưa: phản hồi lần đầu + người xử lý + Đang thực hiện
                y.NgayPhanHoi ??= DateTime.Now; y.NguoiXuLyId ??= nguoi ?? me.Id; y.TinhTrangId ??= 1; y.NgaySua = DateTime.Now; y.NguoiSua = u;
                ry.Update(y);
                _uow.Commit();
                res.Data = new { cv.Id, cv.TenCongViec, DaCo = false };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<List<MODELGoiGio>> GoiGio(GoiGioRequest r)
        {
            var res = new BaseResponse<List<MODELGoiGio>>();
            try { res.Data = _uow.GetRepository<MODELGoiGio>().ExcuteStoredProcedure("sp_DUAN_GOIGIO_TongHop", new[] { new SqlParameter("@iDuAnId", Db(r?.DuAnId)) }).ToList(); }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}
