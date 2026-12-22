using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.HoSoRuiRo.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using MODELS;
namespace REPONSITORY.DUAN.HoSoRuiRo
{
    // QLDA Phase 5 - CRUD hồ sơ pháp lý + nhật ký + rủi ro. GetList LINQ theo DuAnId, soft-delete.
    [RegisterClassAsTransient]
    public class HoSoRuiRoService : IHoSoRuiRoService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public HoSoRuiRoService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region HỒ SƠ PHÁP LÝ
        public BaseResponse<List<DUAN_QUANLYDUAN_HOSOPHAPLY>> GetListHoSo(GetByDuAnRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_HOSOPHAPLY>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOSOPHAPLY>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.LoaiHoSo).ThenByDescending(x => x.NgayBanHanh)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_HOSOPHAPLY> SaveHoSo(HoSoPhapLyRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_HOSOPHAPLY>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_HOSOPHAPLY>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_HOSOPHAPLY { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.LoaiHoSo = request.LoaiHoSo;
                entity.TenHoSo = request.TenHoSo;
                entity.SoVanBan = request.SoVanBan;
                entity.NgayBanHanh = request.NgayBanHanh;
                entity.CoQuanBanHanh = request.CoQuanBanHanh;
                entity.NgayHieuLuc = request.NgayHieuLuc;
                entity.NgayHetHan = request.NgayHetHan;
                entity.TrangThai = request.TrangThai;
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

        public BaseResponse<string> DeleteHoSo(DeleteHoSoRuiRoRequest request)
        {
            return SoftDeleteOne<DUAN_QUANLYDUAN_HOSOPHAPLY>(request.Id);
        }
        #endregion

        #region NHẬT KÝ
        public BaseResponse<List<DUAN_QUANLYDUAN_NHATKY>> GetListNhatKy(GetByDuAnRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_NHATKY>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NHATKY>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderByDescending(x => x.Ngay ?? x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_NHATKY> SaveNhatKy(NhatKyRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_NHATKY>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NHATKY>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_NHATKY { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.DuToanHangMucId = request.DuToanHangMucId;
                entity.Ngay = request.Ngay;
                entity.ThoiTiet = request.ThoiTiet;
                entity.SoNhanLuc = request.SoNhanLuc;
                entity.ThietBi = request.ThietBi;
                entity.NoiDungThucHien = request.NoiDungThucHien;
                entity.KhoiLuongThucHien = request.KhoiLuongThucHien;
                entity.VanDe = request.VanDe;
                entity.NguoiGhi = request.NguoiGhi;
                entity.TrangThai = request.TrangThai;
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

        public BaseResponse<string> DeleteNhatKy(DeleteHoSoRuiRoRequest request)
        {
            return SoftDeleteOne<DUAN_QUANLYDUAN_NHATKY>(request.Id);
        }
        #endregion

        #region RỦI RO / VẤN ĐỀ
        public BaseResponse<List<DUAN_QUANLYDUAN_RUIRO>> GetListRuiRo(GetByDuAnRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_RUIRO>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_RUIRO>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderByDescending(x => x.MucDoUuTien).ThenByDescending(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_RUIRO> SaveRuiRo(RuiRoRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_RUIRO>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_RUIRO>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_RUIRO { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.Loai = request.Loai;
                entity.MoTa = request.MoTa;
                entity.KhaNang = request.KhaNang;
                entity.MucDoAnhHuong = request.MucDoAnhHuong;
                // mức độ ưu tiên: ưu tiên client, nếu trống thì = khả năng × ảnh hưởng
                entity.MucDoUuTien = request.MucDoUuTien ?? ((request.KhaNang ?? 0) * (request.MucDoAnhHuong ?? 0));
                entity.BienPhap = request.BienPhap;
                entity.NguoiPhuTrachId = request.NguoiPhuTrachId;
                entity.NgayPhatHien = request.NgayPhatHien;
                entity.HanXuLy = request.HanXuLy;
                entity.TrangThai = request.TrangThai;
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

        public BaseResponse<string> DeleteRuiRo(DeleteHoSoRuiRoRequest request)
        {
            return SoftDeleteOne<DUAN_QUANLYDUAN_RUIRO>(request.Id);
        }
        #endregion

        #region Helpers
        private BaseResponse<string> SoftDeleteOne<T>(Guid id) where T : class
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<T>();
                var e = repo.Find(BuildByIdPredicate<T>(id));
                if (e != null)
                {
                    var t = typeof(T);
                    t.GetProperty("IsDeleted")?.SetValue(e, true);
                    t.GetProperty("NgayXoa")?.SetValue(e, DateTime.Now);
                    t.GetProperty("NguoiXoa")?.SetValue(e, CurrentUser);
                    repo.Update(e);
                }
                _unitOfWork.Commit();
                response.Data = id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        private static System.Linq.Expressions.Expression<Func<T, bool>> BuildByIdPredicate<T>(Guid id)
        {
            var p = System.Linq.Expressions.Expression.Parameter(typeof(T), "x");
            var body = System.Linq.Expressions.Expression.Equal(
                System.Linq.Expressions.Expression.Property(p, "Id"),
                System.Linq.Expressions.Expression.Constant(id));
            return System.Linq.Expressions.Expression.Lambda<Func<T, bool>>(body, p);
        }
        #endregion
    }
}
