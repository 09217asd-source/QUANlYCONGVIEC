using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.TienDo.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using MODELS;
namespace REPONSITORY.DUAN.TienDo
{
    // QLDA Phase 4 - CRUD tiến độ/Gantt + phụ thuộc. GetList LINQ, soft-delete; xóa công tác cascade con + phụ thuộc.
    [RegisterClassAsTransient]
    public class TienDoGanttService : ITienDoGanttService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public TienDoGanttService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region CÔNG TÁC TIẾN ĐỘ (gắn DuAnId, cây WBS ParentId)
        public BaseResponse<List<DUAN_QUANLYDUAN_TIENDO>> GetListTienDo(GetTienDoByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_TIENDO>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.STT).ThenBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_TIENDO> SaveTienDo(TienDoRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_TIENDO>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_TIENDO { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.GoiThauId = request.GoiThauId;
                entity.ParentId = request.ParentId;
                entity.DuToanHangMucId = request.DuToanHangMucId;
                entity.STT = request.STT;
                entity.MaWBS = request.MaWBS;
                entity.TenCongViec = request.TenCongViec;
                entity.IsNhom = request.IsNhom;
                entity.IsMoc = request.IsMoc;
                entity.KeHoach_TuNgay = request.KeHoach_TuNgay;
                entity.KeHoach_DenNgay = request.KeHoach_DenNgay;
                entity.ThucTe_TuNgay = request.ThucTe_TuNgay;
                entity.ThucTe_DenNgay = request.ThucTe_DenNgay;
                entity.Baseline_TuNgay = request.Baseline_TuNgay;
                entity.Baseline_DenNgay = request.Baseline_DenNgay;
                // thời lượng: ưu tiên client, nếu trống + có mốc kế hoạch thì tự tính (ngày)
                entity.SoNgay = request.SoNgay ?? ((request.KeHoach_TuNgay.HasValue && request.KeHoach_DenNgay.HasValue)
                    ? (double?)(request.KeHoach_DenNgay.Value.Date - request.KeHoach_TuNgay.Value.Date).TotalDays + 1 : null);
                entity.PhanTramHoanThanh = request.PhanTramHoanThanh;
                entity.TrongSo = request.TrongSo;
                entity.NguoiThucHienId = request.NguoiThucHienId;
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

        public BaseResponse<string> DeleteTienDo(DeleteTienDoRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                // xóa mềm công tác con (1 cấp) + mọi phụ thuộc liên quan công tác này
                SoftDeleteChildren<DUAN_QUANLYDUAN_TIENDO>(x => x.ParentId == request.Id && !x.IsDeleted);
                SoftDeleteChildren<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>(x => (x.TienDoId == request.Id || x.TienDoTruocId == request.Id) && !x.IsDeleted);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region PHỤ THUỘC (theo công tác sau = TienDoId)
        public BaseResponse<List<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>> GetListPhuThuoc(GetTienDoByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>()
                    .GetAll(x => x.TienDoId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC> SavePhuThuoc(TienDoPhuThuocRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_TIENDO_PHUTHUOC { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsDeleted = false };

                entity.TienDoId = request.TienDoId;
                entity.TienDoTruocId = request.TienDoTruocId;
                entity.LoaiPhuThuoc = request.LoaiPhuThuoc == 0 ? 1 : request.LoaiPhuThuoc;
                entity.DoTreNgay = request.DoTreNgay;

                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                response.Data = entity;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeletePhuThuoc(DeleteTienDoRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>();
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
            foreach (var e in repo.GetAll(predicate).ToList()) { SetDeleted(e); repo.Update(e); }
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
