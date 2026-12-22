using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.KeHoachVon.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using MODELS;
namespace REPONSITORY.DUAN.KeHoachVon
{
    // QLDA Phase 3 - CRUD kế hoạch vốn + giải ngân. GetList bằng LINQ, soft-delete, xóa KH vốn cascade giải ngân.
    [RegisterClassAsTransient]
    public class KeHoachVonService : IKeHoachVonService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public KeHoachVonService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region KẾ HOẠCH VỐN (gắn DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_KEHOACHVON>> GetListKeHoachVon(GetKeHoachVonByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_KEHOACHVON>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_KEHOACHVON>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderByDescending(x => x.Nam)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_KEHOACHVON> SaveKeHoachVon(KeHoachVonRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_KEHOACHVON>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_KEHOACHVON>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_KEHOACHVON { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.Nam = request.Nam;
                entity.NguonVon = request.NguonVon;
                entity.SoVonKeHoach = request.SoVonKeHoach;
                entity.SoVonDaBoTri = request.SoVonDaBoTri;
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

        public BaseResponse<string> DeleteKeHoachVon(DeleteKeHoachVonRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                SoftDeleteChildren<DUAN_QUANLYDUAN_GIAINGAN>(x => x.KeHoachVonId == request.Id && !x.IsDeleted);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_KEHOACHVON>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region GIẢI NGÂN (gắn DuAnId + KeHoachVonId)
        public BaseResponse<List<DUAN_QUANLYDUAN_GIAINGAN>> GetListGiaiNgan(GetKeHoachVonByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_GIAINGAN>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GIAINGAN>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderByDescending(x => x.NgayGiaiNgan ?? x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_GIAINGAN> SaveGiaiNgan(GiaiNganRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_GIAINGAN>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GIAINGAN>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_GIAINGAN { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.KeHoachVonId = request.KeHoachVonId;
                entity.HopDongId = request.HopDongId;
                entity.DotThanhToanId = request.DotThanhToanId;
                entity.NgayGiaiNgan = request.NgayGiaiNgan;
                entity.SoTien = request.SoTien;
                entity.NguonVon = request.NguonVon;
                entity.ChungTu = request.ChungTu;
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

        public BaseResponse<string> DeleteGiaiNgan(DeleteKeHoachVonRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_GIAINGAN>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region Helpers
        private void SoftDeleteChildren<T>(Expression<Func<T, bool>> predicate) where T : class
        {
            var repo = _unitOfWork.GetRepository<T>();
            foreach (var e in repo.GetAll(predicate).ToList())
            {
                SetDeleted(e);
                repo.Update(e);
            }
        }

        private void SetDeleted<T>(T e) where T : class
        {
            var t = typeof(T);
            t.GetProperty("IsDeleted")?.SetValue(e, true);
            t.GetProperty("NgayXoa")?.SetValue(e, DateTime.Now);
            t.GetProperty("NguoiXoa")?.SetValue(e, CurrentUser);
        }
        #endregion
    }
}
