using Microsoft.EntityFrameworkCore;
using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.DuToan.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using MODELS;
namespace REPONSITORY.DUAN.DuToan
{
    // QLDA Phase 3 - CRUD dự toán + hạng mục/BOQ. GetList bằng LINQ, soft-delete, xóa dự toán cascade hạng mục.
    [RegisterClassAsTransient]
    public class DuToanService : IDuToanService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public DuToanService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region DỰ TOÁN (gắn DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN>> GetListDuToan(GetDuToanByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_DUTOAN> SaveDuToan(DuToanRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_DUTOAN>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_DUTOAN { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.GoiThauId = request.GoiThauId;
                entity.SoHieu = request.SoHieu;
                entity.TenDuToan = request.TenDuToan;
                entity.LoaiDuToan = request.LoaiDuToan;
                entity.TongGiaTri = request.TongGiaTri;
                entity.TrangThai = request.TrangThai;
                entity.NgayLap = request.NgayLap;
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

        public BaseResponse<string> DeleteDuToan(DeleteDuToanRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                // cascade: xóa mềm hạng mục thuộc dự toán trước
                SoftDeleteChildren<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>(x => x.DuToanId == request.Id && !x.IsDeleted);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region HẠNG MỤC / BOQ (gắn DuToanId + DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>> GetListHangMuc(GetDuToanByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>()
                    .GetAll(x => x.DuToanId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.STT)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_DUTOAN_HANGMUC> SaveHangMuc(DuToanHangMucRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                if (request.Id != Guid.Empty && (entity == null || entity.DuToanId != request.DuToanId || entity.DuAnId != request.DuAnId))
                    throw new InvalidOperationException("Chi tiết không thuộc hồ sơ đang sửa.");
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_DUTOAN_HANGMUC { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuToanId = request.DuToanId, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.ParentId = request.ParentId;
                entity.STT = request.STT;
                entity.MaHieu = request.MaHieu;
                entity.NoiDungCongViec = request.NoiDungCongViec;
                entity.DVT = request.DVT;
                entity.KhoiLuong = request.KhoiLuong;
                entity.DonGiaVatLieu = request.DonGiaVatLieu;
                entity.DonGiaNhanCong = request.DonGiaNhanCong;
                entity.DonGiaMay = request.DonGiaMay;
                // đơn giá tổng + thành tiền: ưu tiên client gửi, nếu trống thì tự tính
                entity.DonGia = request.DonGia ?? ((request.DonGiaVatLieu ?? 0) + (request.DonGiaNhanCong ?? 0) + (request.DonGiaMay ?? 0));
                entity.ThanhTien = request.ThanhTien ?? (request.IsNhom ? (double?)null : (request.KhoiLuong ?? 0) * (entity.DonGia ?? 0));
                entity.IsNhom = request.IsNhom;
                entity.GhiChu = request.GhiChu;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = CurrentUser;

                CapNhatTongChiTiet(entity, false);
                if (isNew) repo.Add(entity); else repo.Update(entity);
                _unitOfWork.Commit();
                // Trả về chi tiết độc lập, tránh vòng tham chiếu với hồ sơ cha đang được EF theo dõi.
                response.Data = repo.GetAll(x => x.Id == entity.Id).AsNoTracking().Single();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> DeleteHangMuc(DeleteDuToanRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                // xóa mềm cả hạng mục con (nếu là nhóm)
                SoftDeleteChildren<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>(x => x.ParentId == request.Id && !x.IsDeleted);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null && !e.IsDeleted) { CapNhatTongChiTiet(e, true); SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region Helpers
        // Cập nhật cùng lần Commit với chi tiết. Bỏ giá trị cũ của dòng đang sửa.
        private void CapNhatTongChiTiet(DUAN_QUANLYDUAN_DUTOAN_HANGMUC dong, bool xoa)
        {
            var cha = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN>();
            var hoSo = cha.Find(x => x.Id == dong.DuToanId && x.DuAnId == dong.DuAnId && !x.IsDeleted)
                ?? throw new InvalidOperationException("Không tìm thấy hồ sơ trong dự án.");
            var tong = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>()
                .GetAll(x => x.DuToanId == dong.DuToanId && x.Id != dong.Id && !x.IsDeleted && !x.IsNhom && (!xoa || x.ParentId != dong.Id))
                .Sum(x => x.ThanhTien) ?? 0;
            hoSo.TongGiaTri = tong + (!dong.IsNhom && !xoa ? (dong.ThanhTien ?? 0) : 0);
            hoSo.NgaySua = DateTime.Now;
            hoSo.NguoiSua = CurrentUser;
            cha.Update(hoSo);
        }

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
