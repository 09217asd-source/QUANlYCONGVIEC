using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.DinhKem.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using MODELS;
namespace REPONSITORY.DUAN.DinhKem
{
    // QLDA Phase 7 - CRUD đính kèm dùng chung (polymorphic RefId/RefType). Soft-delete.
    [RegisterClassAsTransient]
    public class DinhKemService : IDinhKemService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public DinhKemService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        public BaseResponse<List<DUAN_QUANLYDUAN_DINHKEM>> GetList(GetDinhKemRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_DINHKEM>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DINHKEM>()
                    .GetAll(x => x.RefId == request.RefId && x.RefType == request.RefType && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_DINHKEM> Save(SaveDinhKemRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_DINHKEM>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DINHKEM>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_DINHKEM { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, RefId = request.RefId, RefType = request.RefType, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsDeleted = false };

                entity.TenFile = request.TenFile;
                entity.TenMoRong = request.TenMoRong;
                entity.DoLon = request.DoLon;
                entity.Url = request.Url;
                entity.TenTapTinFull = request.TenTapTinFull;
                entity.GhiChu = request.GhiChu;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> Delete(DeleteDinhKemRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DINHKEM>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { e.IsDeleted = true; repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
