using Microsoft.EntityFrameworkCore;
using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS.DUAN.NghiemThu.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using MODELS;
namespace REPONSITORY.DUAN.NghiemThu
{
    // QLDA Phase 3 - CRUD nghiệm thu KL + chi tiết. GetList bằng LINQ, soft-delete, xóa phiếu cascade chi tiết.
    [RegisterClassAsTransient]
    public class NghiemThuService : INghiemThuService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public NghiemThuService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private string CurrentUser => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        #region PHIẾU NGHIỆM THU (gắn DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL>> GetListNghiemThu(GetNghiemThuByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL>()
                    .GetAll(x => x.DuAnId == request.ParentId && !x.IsDeleted)
                    .OrderByDescending(x => x.NgayNghiemThu ?? x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL> SaveNghiemThu(NghiemThuRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_NGHIEMTHU_KL { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.HopDongId = request.HopDongId;
                entity.DotThanhToanId = request.DotThanhToanId;
                entity.SoBienBan = request.SoBienBan;
                entity.TenDot = request.TenDot;
                entity.NgayNghiemThu = request.NgayNghiemThu;
                entity.TongGiaTri = request.TongGiaTri;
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

        public BaseResponse<string> DeleteNghiemThu(DeleteNghiemThuRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                SoftDeleteChildren<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>(x => x.NghiemThuId == request.Id && !x.IsDeleted);
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL>();
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null) { SetDeleted(e); repo.Update(e); }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        #endregion

        #region CHI TIẾT KHỐI LƯỢNG (gắn NghiemThuId + DuAnId)
        public BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>> GetListChiTiet(GetNghiemThuByParentRequest request)
        {
            var response = new BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>()
                    .GetAll(x => x.NghiemThuId == request.ParentId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET> SaveChiTiet(NghiemThuChiTietRequest request)
        {
            var response = new BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>();
                var entity = request.Id != Guid.Empty ? repo.Find(x => x.Id == request.Id && !x.IsDeleted) : null;
                if (request.Id != Guid.Empty && (entity == null || entity.NghiemThuId != request.NghiemThuId || entity.DuAnId != request.DuAnId))
                    throw new InvalidOperationException("Chi tiết không thuộc hồ sơ đang sửa.");
                bool isNew = entity == null;
                if (isNew) entity = new DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET { Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id, NghiemThuId = request.NghiemThuId, DuAnId = request.DuAnId, NgayTao = DateTime.Now, NguoiTao = CurrentUser, IsActived = true, IsDeleted = false };

                entity.DuToanHangMucId = request.DuToanHangMucId;
                entity.NoiDungCongViec = request.NoiDungCongViec;
                entity.DVT = request.DVT;
                entity.KhoiLuongHopDong = request.KhoiLuongHopDong;
                entity.KhoiLuongLuyKeTruoc = request.KhoiLuongLuyKeTruoc;
                entity.KhoiLuongKyNay = request.KhoiLuongKyNay;
                entity.DonGia = request.DonGia;
                // thành tiền kỳ này: ưu tiên client gửi, nếu trống thì tự tính
                entity.ThanhTienKyNay = request.ThanhTienKyNay ?? ((request.KhoiLuongKyNay ?? 0) * (request.DonGia ?? 0));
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

        public BaseResponse<string> DeleteChiTiet(DeleteNghiemThuRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>();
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
        private void CapNhatTongChiTiet(DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET dong, bool xoa)
        {
            var cha = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL>();
            var hoSo = cha.Find(x => x.Id == dong.NghiemThuId && x.DuAnId == dong.DuAnId && !x.IsDeleted)
                ?? throw new InvalidOperationException("Không tìm thấy hồ sơ trong dự án.");
            var tong = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>()
                .GetAll(x => x.NghiemThuId == dong.NghiemThuId && x.Id != dong.Id && !x.IsDeleted)
                .Sum(x => x.ThanhTienKyNay) ?? 0;
            hoSo.TongGiaTri = tong + (!xoa ? (dong.ThanhTienKyNay ?? 0) : 0);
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
