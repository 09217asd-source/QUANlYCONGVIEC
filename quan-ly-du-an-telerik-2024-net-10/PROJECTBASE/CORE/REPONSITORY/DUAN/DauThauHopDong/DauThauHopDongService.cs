using MODELS.DUAN.GIOCONG;
using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.DauThauHopDong.Requests;
using System;
using MODELS;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;

namespace REPONSITORY.DUAN.DauThauHopDong
{
    // QLDA 360 Phase 2 - CRUD đấu thầu/hợp đồng. GetList bằng LINQ (không phụ thuộc SP), soft-delete.
    [RegisterClassAsTransient]
    public class DauThauHopDongService : IDauThauHopDongService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public DauThauHopDongService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region LOẠI HỢP ĐỒNG
        public BaseResponse<List<DM_LOAIHOPDONG>> GetListLoaiHopDong()
        {
            var response = new BaseResponse<List<DM_LOAIHOPDONG>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DM_LOAIHOPDONG>()
                    .GetAll(x => !x.IsDeleted)
                    .OrderBy(x => x.TenGoi)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region GÓI THẦU (gắn DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_GOITHAU>> GetListGoiThau(GetDauThauByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_GOITHAU>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GOITHAU>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_GOITHAU> SaveGoiThau(GoiThauRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_GOITHAU>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GOITHAU>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_GOITHAU { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.MaGoiThau = request.MaGoiThau;
                entity.TenGoiThau = request.TenGoiThau;
                entity.LoaiMuaSam = request.LoaiMuaSam;
                entity.HinhThucLuaChon = request.HinhThucLuaChon;
                entity.GiaGoiThau = request.GiaGoiThau;
                entity.NguonVon = request.NguonVon;
                entity.TrangThai = request.TrangThai;
                entity.NgayMoiThau = request.NgayMoiThau;
                entity.NgayDongThau = request.NgayDongThau;
                entity.NgayChonThau = request.NgayChonThau;
                entity.NgayKyHD = request.NgayKyHD;
                entity.SoNhaThauNop = request.SoNhaThauNop;
                entity.GhiChu = request.GhiChu;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = CurrentUser;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeleteGoiThau(DeleteDauThauRequest request)
            => SoftDelete<DUAN_QUANLYDUAN_GOITHAU>(request.Id);
        #endregion

        #region HỢP ĐỒNG (gắn DuAnId + GoiThauId)
        public BaseResponse<List<DUAN_QUANLYDUAN_HOPDONG>> GetListHopDong(GetDauThauByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_HOPDONG>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>()
                    .GetAll(x => x.GoiThauId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // 04/12: màn Quản lý gói thầu — mọi gói thầu (chưa xoá) của mọi dự án còn tồn tại + số hợp đồng / tổng giá trị HĐ gắn với gói. Chỉ đọc.
        public BaseResponse<object> GetAllGoiThau()
        {
            var response = new BaseResponse<object>();
            try
            {
                var gts = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GOITHAU>().GetAll(x => !x.IsDeleted).ToList();
                var duAnIds = gts.Select(x => x.DuAnId).Distinct().ToList();
                var gtIds = gts.Select(x => (Guid?)x.Id).ToList();
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnIds.Contains(x.Id) && !x.IsDeleted)
                    .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn }).ToList().ToDictionary(x => x.Id);
                var hd = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>().GetAll(x => gtIds.Contains(x.GoiThauId) && !x.IsDeleted)
                    .Select(x => new { x.GoiThauId, x.GiaTriHopDong }).ToList()
                    .GroupBy(x => x.GoiThauId!.Value).ToDictionary(g => g.Key, g => new { So = g.Count(), GiaTri = g.Sum(v => v.GiaTriHopDong ?? 0) });
                response.Data = gts.Where(g => duAn.ContainsKey(g.DuAnId)).Select(g =>
                {
                    var h = hd.TryGetValue(g.Id, out var a) ? a : null;
                    return new
                    {
                        g.Id, g.DuAnId, duAn[g.DuAnId].MaDuAn, duAn[g.DuAnId].TenDuAn,
                        g.MaGoiThau, g.TenGoiThau, g.LoaiMuaSam, g.HinhThucLuaChon, g.GiaGoiThau, g.NguonVon, g.TrangThai,
                        g.NgayMoiThau, g.NgayDongThau, g.NgayChonThau, g.NgayKyHD, g.SoNhaThauNop, g.GhiChu, g.NgayTao,
                        SoHopDong = h?.So ?? 0, GiaTriHopDong = h?.GiaTri ?? 0
                    };
                }).OrderByDescending(x => x.NgayMoiThau ?? x.NgayTao).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // 04/12/2026 — Màn «Quản lý hợp đồng» (phân hệ Dự án): MỌI hợp đồng của mọi dự án + tổng phụ lục / đợt thanh toán. Chỉ đọc.
        public BaseResponse<object> GetAllHopDong()
        {
            var response = new BaseResponse<object>();
            try
            {
                var hds = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>().GetAll(x => !x.IsDeleted).ToList();
                var duAnIds = hds.Select(x => x.DuAnId).Distinct().ToList();
                var gtIds = hds.Where(x => x.GoiThauId.HasValue).Select(x => x.GoiThauId!.Value).Distinct().ToList();
                var hdIds = hds.Select(x => x.Id).ToList();
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnIds.Contains(x.Id) && !x.IsDeleted)
                    .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn }).ToList().ToDictionary(x => x.Id);
                var goiThau = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GOITHAU>().GetAll(x => gtIds.Contains(x.Id))
                    .Select(x => new { x.Id, x.TenGoiThau }).ToList().ToDictionary(x => x.Id, x => x.TenGoiThau);
                var loai = _unitOfWork.GetRepository<DM_LOAIHOPDONG>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var pl = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHULUCHD>().GetAll(x => hdIds.Contains(x.HopDongId) && !x.IsDeleted)
                    .Select(x => new { x.HopDongId, x.GiaTriThayDoi }).ToList()
                    .GroupBy(x => x.HopDongId).ToDictionary(g => g.Key, g => new { So = g.Count(), GiaTri = g.Sum(v => v.GiaTriThayDoi ?? 0) });
                var dot = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>().GetAll(x => hdIds.Contains(x.HopDongId) && !x.IsDeleted)
                    .Select(x => new { x.HopDongId, x.SoTien, x.DaThanhToan }).ToList()
                    .GroupBy(x => x.HopDongId).ToDictionary(g => g.Key, g => new { So = g.Count(), DaTT = g.Where(v => v.DaThanhToan).Sum(v => v.SoTien ?? 0), KeHoach = g.Sum(v => v.SoTien ?? 0) });
                response.Data = hds.Where(h => duAn.ContainsKey(h.DuAnId)).Select(h =>
                {
                    var p = pl.TryGetValue(h.Id, out var a) ? a : null;
                    var d = dot.TryGetValue(h.Id, out var b) ? b : null;
                    double giaTri = (h.GiaTriHopDong ?? 0) + (p?.GiaTri ?? 0);
                    return new
                    {
                        h.Id, h.DuAnId, duAn[h.DuAnId].MaDuAn, duAn[h.DuAnId].TenDuAn,
                        h.GoiThauId, TenGoiThau = h.GoiThauId.HasValue && goiThau.TryGetValue(h.GoiThauId.Value, out var tg) ? tg : null,
                        h.SoHopDong, h.TenHopDong, h.LoaiHopDongId,
                        TenLoaiHopDong = h.LoaiHopDongId.HasValue && loai.TryGetValue(h.LoaiHopDongId.Value, out var tl) ? tl : null,
                        h.NhaThau, h.NhaThauId, h.LoaiTinhPhi, h.DonGiaGio, h.ChuKyThueBaoThang, h.GiaTriMoiKy, h.SoGioGoi, h.GiaTriHopDong, h.NgayKy, h.HieuLuc_TuNgay, h.HieuLuc_DenNgay, h.BaoHanh_TuNgay, h.BaoHanh_DenNgay,
                        h.TrangThai, h.GhiChu, h.NgayTao,
                        SoPhuLuc = p?.So ?? 0, GiaTriPhuLuc = p?.GiaTri ?? 0, GiaTriSauPhuLuc = giaTri,
                        SoDot = d?.So ?? 0, DaThanhToan = d?.DaTT ?? 0, ConLai = giaTri - (d?.DaTT ?? 0)
                    };
                }).OrderByDescending(x => x.NgayKy ?? x.NgayTao).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // 14/12/2026 NGUYÊN TẮC CHUNG (chủ dự án): Giá trị HĐ dự án = tổng các hợp đồng (DOCUMENTS/DuAn/duan_giatrihd_tong_hopdong_14-12.sql).
        // Gọi sau mọi lần lưu / xoá hợp đồng; lỗi đồng bộ không chặn việc lưu.
        private void DongBoGiaTriHD(Guid duAnId)
        {
            if (duAnId == Guid.Empty) return;
            try { _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().ExcuteStoredProcedure("sp_DUAN_GiaTriHD_DongBo", new Microsoft.Data.SqlClient.SqlParameter("@iDuAnId", duAnId)); } catch { }
        }
        public BaseResponse<DUAN_QUANLYDUAN_HOPDONG> SaveHopDong(HopDongRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_HOPDONG>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_HOPDONG { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.GoiThauId = request.GoiThauId;
                entity.SoHopDong = request.SoHopDong;
                entity.TenHopDong = request.TenHopDong;
                entity.LoaiHopDongId = request.LoaiHopDongId;
                entity.NhaThau = request.NhaThau;
                entity.NhaThauId = request.NhaThauId;
                entity.GiaTriHopDong = request.GiaTriHopDong;
                entity.NgayKy = request.NgayKy;
                entity.HieuLuc_TuNgay = request.HieuLuc_TuNgay;
                entity.HieuLuc_DenNgay = request.HieuLuc_DenNgay;
                entity.BaoHanh_TuNgay = request.BaoHanh_TuNgay;
                entity.BaoHanh_DenNgay = request.BaoHanh_DenNgay;
                entity.TrangThai = request.TrangThai;
                entity.GhiChu = request.GhiChu;
                entity.LoaiTinhPhi = request.LoaiTinhPhi is >= 1 and <= 4 ? request.LoaiTinhPhi : null;
                entity.DonGiaGio = request.DonGiaGio is >= 0 ? request.DonGiaGio : null;
                entity.ChuKyThueBaoThang = request.ChuKyThueBaoThang is > 0 and <= 60 ? request.ChuKyThueBaoThang : null;
                entity.GiaTriMoiKy = request.GiaTriMoiKy is >= 0 ? request.GiaTriMoiKy : null;
                entity.SoGioGoi = request.SoGioGoi is > 0 ? request.SoGioGoi : null;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = CurrentUser;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                DongBoGiaTriHD(entity.DuAnId);   // 14/12: Giá trị HĐ dự án = tổng các hợp đồng
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeleteHopDong(DeleteDauThauRequest request)
        {
            // cascade: xóa mềm phụ lục + đợt thanh toán của hợp đồng
            var response = new BaseResponse<string>();
            try
            {
                SoftDeleteChildren<DUAN_QUANLYDUAN_PHULUCHD>(x => x.HopDongId == request.Id);
                SoftDeleteChildren<DUAN_QUANLYDUAN_DOTTHANHTOAN>(x => x.HopDongId == request.Id);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { e.IsDeleted = true; e.NgayXoa = DateTime.Now; e.NguoiXoa = CurrentUser; repo.Update(e); }
                _unitOfWork.Commit();
                if (e != null) DongBoGiaTriHD(e.DuAnId);   // 14/12: Giá trị HĐ dự án = tổng các hợp đồng còn lại
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region PHỤ LỤC (gắn HopDongId + DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_PHULUCHD>> GetListPhuLuc(GetDauThauByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_PHULUCHD>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHULUCHD>()
                    .GetAll(x => x.HopDongId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_PHULUCHD> SavePhuLuc(PhuLucRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_PHULUCHD>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHULUCHD>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_PHULUCHD { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, HopDongId = request.HopDongId, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.SoPhuLuc = request.SoPhuLuc;
                entity.NgayKy = request.NgayKy;
                entity.NoiDung = request.NoiDung;
                entity.GiaTriThayDoi = request.GiaTriThayDoi;
                entity.SoNgayThayDoi = request.SoNgayThayDoi;
                entity.GhiChu = request.GhiChu;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = CurrentUser;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeletePhuLuc(DeleteDauThauRequest request)
            => SoftDelete<DUAN_QUANLYDUAN_PHULUCHD>(request.Id);
        #endregion

        #region ĐỢT THANH TOÁN (gắn HopDongId + DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_DOTTHANHTOAN>> GetListDotThanhToan(GetDauThauByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_DOTTHANHTOAN>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>()
                    .GetAll(x => x.HopDongId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.SoDot)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // Mốc thanh toán của cả dự án (mọi hợp đồng) — hiển thị trên Gantt dự án
        public BaseResponse<List<object>> GetDotTheoDuAn(Guid duAnId)
        {
            var response = new BaseResponse<List<object>>();
            try
            {
                var hd = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOPDONG>().GetAll(x => x.DuAnId == duAnId && !x.IsDeleted).ToList().ToDictionary(x => x.Id, x => x.SoHopDong ?? x.TenHopDong);
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>().GetAll(x => x.DuAnId == duAnId && !x.IsDeleted).ToList()
                    .OrderBy(x => x.NgayNghiemThu?.ToDateTime(TimeOnly.MinValue) ?? x.NgayThucTe ?? x.NgayDuKien ?? DateTime.MaxValue)
                    .Select(x => (object)new { x.Id, x.HopDongId, SoHopDong = hd.GetValueOrDefault(x.HopDongId), x.SoDot, x.TenDot, x.MocDieuKien, x.SoTien, x.TyLePhanTram,
                        x.NgayDuKien, x.NgayThucTe, x.NgayNghiemThu, x.NgayXuatHoaDon, x.SoHoaDon, x.DaThanhToan }).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_DOTTHANHTOAN> SaveDotThanhToan(DotThanhToanRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_DOTTHANHTOAN>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_DOTTHANHTOAN { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, HopDongId = request.HopDongId, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.SoDot = request.SoDot;
                entity.TenDot = request.TenDot;
                entity.MocDieuKien = request.MocDieuKien;
                entity.TyLePhanTram = request.TyLePhanTram;
                entity.SoTien = request.SoTien;
                entity.NgayDuKien = request.NgayDuKien;
                entity.NgayThucTe = request.NgayThucTe;
                entity.NgayNghiemThu = request.NgayNghiemThu.HasValue ? DateOnly.FromDateTime(request.NgayNghiemThu.Value) : null;
                entity.DaThanhToan = request.DaThanhToan;
                entity.DeNghiThanhToanId = request.DeNghiThanhToanId;
                entity.GhiChu = request.GhiChu;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = CurrentUser;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeleteDotThanhToan(DeleteDauThauRequest request)
            => SoftDelete<DUAN_QUANLYDUAN_DOTTHANHTOAN>(request.Id);
        #endregion

        #region Helpers
        // Xóa mềm 1 bản ghi theo Id (tự Commit). Dùng var để không phụ thuộc tên interface repository của DATABASECONNECT.
        private BaseResponse<string> SoftDelete<T>(Guid id) where T : class
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<T>();
                var e = repo.Find(BuildIdPredicate<T>(id));
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // Xóa mềm các bản ghi con khớp điều kiện (KHÔNG tự Commit — để nơi gọi commit một lần).
        private void SoftDeleteChildren<T>(Expression<Func<T, bool>> predicate) where T : class
        {
            var repo = _unitOfWork.GetRepository<T>();
            foreach (var e in repo.GetAll(predicate).ToList())
            {
                SetDeleted(e);
                repo.Update(e);
            }
        }

        // Set cột audit xóa mềm chung cho mọi entity đấu thầu (đều có IsDeleted/NgayXoa/NguoiXoa).
        private void SetDeleted<T>(T e) where T : class
        {
            var t = typeof(T);
            t.GetProperty("IsDeleted")?.SetValue(e, true);
            t.GetProperty("NgayXoa")?.SetValue(e, DateTime.Now);
            t.GetProperty("NguoiXoa")?.SetValue(e, CurrentUser);
        }

        private static Expression<Func<T, bool>> BuildIdPredicate<T>(Guid id)
        {
            var p = Expression.Parameter(typeof(T), "x");
            var body = Expression.Equal(Expression.Property(p, "Id"), Expression.Constant(id));
            return Expression.Lambda<Func<T, bool>>(body, p);
        }
        #endregion
    
        // ===== Phase 9 (30/11/2026): lập đợt thanh toán T&M từ giờ công đã duyệt (sp_DUAN_HOPDONG_LapDotTM) =====
        public BaseResponse<MODELLapDotTMKetQua> LapDotTM(LapDotTMRequest request)
        {
            var response = new BaseResponse<MODELLapDotTMKetQua>();
            try
            {
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == CurrentUser && !x.IsDeleted)
                         ?? throw new Exception("Không tồn tại dữ liệu tài khoản.");
                var parameters = new[]
                {
                    new Microsoft.Data.SqlClient.SqlParameter("@iUserNameId", me.Id),
                    new Microsoft.Data.SqlClient.SqlParameter("@iHopDongId", request.HopDongId),
                    new Microsoft.Data.SqlClient.SqlParameter("@iTuNgay", request.TuNgay),
                    new Microsoft.Data.SqlClient.SqlParameter("@iDenNgay", request.DenNgay),
                    new Microsoft.Data.SqlClient.SqlParameter("@iXemTruoc", request.XemTruoc)
                };
                var kq = _unitOfWork.GetRepository<MODELLapDotTMKetQua>().ExcuteStoredProcedure("sp_DUAN_HOPDONG_LapDotTM", parameters).FirstOrDefault();
                if (kq == null) throw new Exception("Không nhận được kết quả lập đợt.");
                if (!kq.Ok && !request.XemTruoc) throw new Exception(kq.ThongBao);
                response.Data = kq;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
}
}
