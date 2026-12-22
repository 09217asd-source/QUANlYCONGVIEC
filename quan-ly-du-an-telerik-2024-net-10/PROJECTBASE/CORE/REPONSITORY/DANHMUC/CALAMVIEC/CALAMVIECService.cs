using AngleSharp.Common;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.BASE;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using MODELS.DANHMUC.CALAMVIEC.Request;
using MODELS.DANHMUC.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;

namespace REPONSITORY.DANHMUC.CALAMVIEC
{
    [RegisterClassAsTransient]
    public class CALAMVIECService : ICALAMVIECService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public CALAMVIECService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllCaLamViecRequest request)
        {
            var time = TimeOnly.FromTimeSpan(DateTime.Now.TimeOfDay);

            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>()
                .GetAll(x => x.IsActived && !x.IsDeleted && (!request.IsChiLayCaNoiBo || x.IsNoiBo == true))
                .ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenCa,
                Value = x.Id.ToString(),
                IsSelected = (x.ThoiGianBatDau.GetValueOrDefault() <= time && time <= x.ThoiGianKetThuc.GetValueOrDefault() && x.IsNoiBo)
            }).OrderBy(x => x.Text).ToList();

            // Fix: Check response.Data instead of data
            if (response.Data.Count > 0 && !response.Data.Any(x => x.IsSelected))
            {
                response.Data[0].IsSelected = true;  // Fix: Now setting IsSelected correctly
            }

            return response;
        }
    
        // ===== Danh mục gọn (30/11/2026): danh sách / lưu / xóa mềm =====
        private string TenNguoiDung => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";
        private static TimeOnly? DocGio(string? s) => TimeOnly.TryParse(s, out var t) ? t : (TimeOnly?)null;

        public BaseResponse<List<DMCaLamViecRow>> DanhSach()
        {
            var response = new BaseResponse<List<DMCaLamViecRow>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>().GetAll(x => !x.IsDeleted).ToList()
                    .OrderBy(x => x.ThoiGianBatDau).ThenBy(x => x.TenCa)
                    .Select(x => new DMCaLamViecRow
                    {
                        Id = x.Id, TenCa = x.TenCa, KyHieu = x.KyHieu, GhiChu = x.GhiChu, IsNoiBo = x.IsNoiBo, IsActived = x.IsActived,
                        ThoiGianBatDau = x.ThoiGianBatDau?.ToString("HH:mm"), ThoiGianKetThuc = x.ThoiGianKetThuc?.ToString("HH:mm")
                    }).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DMCaLamViecRow> Luu(DMCaLamViecRow request)
        {
            var response = new BaseResponse<DMCaLamViecRow>();
            try
            {
                if (string.IsNullOrWhiteSpace(request.TenCa)) throw new Exception("Tên ca không được để trống");
                var bd = DocGio(request.ThoiGianBatDau); var kt = DocGio(request.ThoiGianKetThuc);
                if (bd == null || kt == null) throw new Exception("Giờ bắt đầu / kết thúc không hợp lệ (HH:mm)");
                var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>();
                var ten = request.TenCa.Trim();
                if (repo.GetAll(x => !x.IsDeleted && x.Id != request.Id && x.TenCa == ten).Any()) throw new Exception("Tên ca đã tồn tại");
                var e = request.Id == Guid.Empty ? null : repo.Find(x => x.Id == request.Id && !x.IsDeleted);
                bool moi = e == null;
                if (moi)
                {
                    if (request.Id != Guid.Empty) throw new Exception("Không tìm thấy dữ liệu");
                    e = new ENTITIES.DBContent.DM_CALAMVIEC { Id = Guid.NewGuid(), NgayTao = DateTime.Now, NguoiTao = TenNguoiDung };
                }
                e.TenCa = ten; e.KyHieu = request.KyHieu?.Trim(); e.GhiChu = request.GhiChu?.Trim();
                e.ThoiGianBatDau = bd; e.ThoiGianKetThuc = kt; e.IsNoiBo = request.IsNoiBo; e.IsActived = request.IsActived;
                e.NgaySua = DateTime.Now; e.NguoiSua = TenNguoiDung;
                if (moi) repo.Add(e); else repo.Update(e);
                _unitOfWork.Commit();
                request.Id = e.Id; request.TenCa = ten;
                response.Data = request;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> Xoa(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>();
                var e = repo.Find(x => x.Id == request.Id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dữ liệu");
                e.IsDeleted = true; e.NgayXoa = DateTime.Now; e.NguoiXoa = TenNguoiDung;
                repo.Update(e); _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
