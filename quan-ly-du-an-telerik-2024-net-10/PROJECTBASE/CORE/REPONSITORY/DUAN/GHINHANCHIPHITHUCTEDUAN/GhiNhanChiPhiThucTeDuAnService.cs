using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using NetTopologySuite.Index.HPRtree;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;

namespace REPONSITORY.DUAN.GHINHANCHIPHITHUCTEDUAN
{
    [RegisterClassAsTransient]
    public class GhiNhanChiPhiThucTeDuAnService: IGhiNhanChiPhiThucTeDuAnService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public GhiNhanChiPhiThucTeDuAnService(
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IHttpContextAccessor contextAccessor,
            IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }
        public BaseResponse<GetListPagingResponse> GetList(GetListGhiNhanChiPhiThucTeDuAnRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELGhiNhanChiPhiThucTeDuAn>()
                    .ExcuteStoredProcedure("sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<GetListPagingResponse> GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList(GetByIdRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iKeHoachId", request.Id),
                    new SqlParameter("@iPageIndex", 0),
                    new SqlParameter("@iRowsPerPage", int.MaxValue),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>()
                    .ExcuteStoredProcedure("sp_DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse
                {
                    PageIndex = 0,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest>();
            try
            {
                var plan = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>()
                    .Find(x => x.Id == request.Id);

                if (plan == null)
                    throw new Exception("Không tìm thấy thông tin");

                
                var result = _mapper.Map<PostGhiNhanChiPhiThucTeDuAnRequest>(plan);
                result.ListTepDinhKem = GetListTepDinhKem(result.Id);

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest>();
            try
            {
                var result = new PostGhiNhanChiPhiThucTeDuAnRequest();
                //Lấy thông tin kế hoạch
                result = _unitOfWork.GetRepository<PostGhiNhanChiPhiThucTeDuAnRequest>().ExcuteStoredProcedure("sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetByPost", new[]
                {
                    new SqlParameter("@iKeHoachId", request.Id),
                }).FirstOrDefault();

                //Lấy thông tin khoản chi
                var plan = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>()
                    .GetAll(x => x.KeHoachId == request.Id).ToList();

                if (plan.Count == 0)
                {
                    result.ChiTiets = new List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>();
                    result.IsEdit = false;                    
                }
                else
                {
                    result.ChiTiets = plan.Select(x =>
                    {
                        var tepDinhKemIds = _unitOfWork
                            .GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().GetAll()
                            .Where(t => t.LienKetId == x.Id)
                            .Select(t => t.Id)
                            .ToList();

                        return new PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest
                        {
                            Id = x.Id,
                            KeHoachId = x.KeHoachId,
                            DongKeHoachId = x.DongKeHoachId,
                            NhomViecId = x.NhomViecId,
                            TenNhomViec = x.TenNhomViec,
                            NoiDungChi = x.NoiDungChi,
                            NgayChi = x.NgayChi,
                            SoNhanSu = x.SoNhanSu,
                            KhoiLuongDat = x.KhoiLuongDat,
                            SoLuong = x.SoLuong,
                            DVT = x.DVT,
                            ThoiGian = x.ThoiGian,
                            DonGiaChi = x.DonGiaChi,
                            ThanhTienThucTe = x.ThanhTienThucTe,
                            NguonId = x.NguonId,
                            TenNguon = x.TenNguon,
                            GhiChu = x.GhiChu,
                            TrangThaiId = x.TrangThaiId,
                            ListTepDinhKem = GetListTepDinhKem(x.Id),
                            TepDinhKemIDs = System.Text.Json.JsonSerializer.Serialize(tepDinhKemIds)
                        };
                    }).ToList();
                    result.IsEdit = true;
                }

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<MODELGhiNhanChiPhiThucTeDuAn> InsertOrUpdate(PostGhiNhanChiPhiThucTeDuAnRequest request)
        {
            var response = new BaseResponse<MODELGhiNhanChiPhiThucTeDuAn>();
            try
            {
                if (request.Id == Guid.Empty)
                    throw new Exception("Kế hoạch không hợp lệ.");

                var detailsRequest = request.ChiTiets ?? new List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>();
                double tongChiPhi = (double)detailsRequest.Sum(x => x.ThanhTienThucTe);
                var now = DateTime.Now;

                //Xử lý thông tin khoản chi
                foreach (var d in detailsRequest)
                {
                    var existingDetail = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Find(x => x.Id == d.Id);
                    if (existingDetail == null)
                    {
                        var detail = new DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI
                        {
                            Id = Guid.NewGuid(),
                            KeHoachId = d.KeHoachId,
                            DongKeHoachId = d.DongKeHoachId,
                            NhomViecId = d.NhomViecId,
                            TenNhomViec = d.TenNhomViec,
                            NoiDungChi = d.NoiDungChi,
                            NgayChi = d.NgayChi,
                            SoNhanSu = d.SoNhanSu,
                            KhoiLuongDat = d.KhoiLuongDat,
                            SoLuong = d.SoLuong,
                            DVT = d.DVT,
                            ThoiGian = d.ThoiGian,
                            DonGiaChi = d.DonGiaChi,
                            ThanhTienThucTe = d.ThanhTienThucTe,
                            NguonId = d.NguonId,
                            TenNguon = d.TenNguon,
                            GhiChu = d.GhiChu,
                            TrangThaiId = d.TrangThaiId
                        };

                        _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Add(detail);

                        #region Thêm tài liệu đính kèm
                        if (d.TepDinhKemIDs != null)
                        {
                            var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(d.TepDinhKemIDs);

                            List<MODELTepDinhKem> lstAttachment = [];
                            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(detail.Id, _webHostEnvironment.WebRootPath, "GHINHANCHIPHITHUCTEDUAN", d.FolderUpload);
                            foreach (var attachment in lstAttachment)
                            {
                                var tepDinhKem = new ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM
                                {
                                    Id = attachment.Id,
                                    LienKetId = detail.Id,
                                    TenFile = attachment.TenFile,
                                    TenMoRong = attachment.TenMoRong,
                                    DoLon = attachment.DoLon.Value,
                                    Url = attachment.Url
                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().Add(tepDinhKem);
                            }
                        }
                        #endregion
                    }
                    else
                    {
                        existingDetail.KeHoachId = d.KeHoachId;
                        existingDetail.DongKeHoachId = d.DongKeHoachId;
                        existingDetail.NhomViecId = d.NhomViecId;
                        existingDetail.TenNhomViec = d.TenNhomViec;
                        existingDetail.NoiDungChi = d.NoiDungChi;
                        existingDetail.NgayChi = d.NgayChi;
                        existingDetail.SoNhanSu = d.SoNhanSu;
                        existingDetail.KhoiLuongDat = d.KhoiLuongDat;
                        existingDetail.SoLuong = d.SoLuong;
                        existingDetail.DVT = d.DVT;
                        existingDetail.ThoiGian = d.ThoiGian;
                        existingDetail.DonGiaChi = d.DonGiaChi;
                        existingDetail.ThanhTienThucTe = d.ThanhTienThucTe;
                        existingDetail.NguonId = d.NguonId;
                        existingDetail.TenNguon = d.TenNguon;
                        existingDetail.GhiChu = d.GhiChu;
                        existingDetail.TrangThaiId = d.TrangThaiId;

                        _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Update(existingDetail);

                        #region Thêm tài liệu đính kèm
                        if (d.TepDinhKemIDs != null)
                        {
                            var dinhKemIds = string.IsNullOrWhiteSpace(d.TepDinhKemIDs)
                                ? new List<Guid>()
                                : JsonSerializer.Deserialize<List<Guid>>(d.TepDinhKemIDs) ?? new List<Guid>();

                            var ListDinhKemCanXoa = _unitOfWork
                                .GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>()
                                .GetAll(x => x.LienKetId == existingDetail.Id
                                    && !dinhKemIds.Contains(x.Id))
                                .ToList();
                            foreach (var attachment in ListDinhKemCanXoa)
                            {
                                string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                                if (System.IO.File.Exists(fileDelete))
                                    MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                            }
                            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                            List<MODELTepDinhKem> lstAttachment = new();
                            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(existingDetail.Id, _webHostEnvironment.WebRootPath, "GHINHANCHIPHITHUCTEDUAN", d.FolderUpload);
                            foreach (var attachment in lstAttachment)
                            {
                                ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM tepDinhKem = new()
                                {
                                    Id = attachment.Id,
                                    LienKetId = existingDetail.Id,
                                    TenFile = attachment.TenFile,
                                    TenMoRong = attachment.TenMoRong,
                                    DoLon = attachment.DoLon.Value,
                                    Url = attachment.Url
                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().Add(tepDinhKem);
                            }
                        }
                        #endregion
                    }
                }
                _unitOfWork.Commit();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request.Ids == null || !request.Ids.Any())
                    throw new Exception("Danh sách xóa không hợp lệ.");

                var now = DateTime.Now;
                var duAnIds = new HashSet<Guid>();

                foreach (var id in request.Ids)
                {
                    var plan = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().GetAll(x => x.KeHoachId == id).ToList();

                    foreach (var item in plan)
                    {
                        _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Delete(item);

                        var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>()
                        .GetAll(x => x.LienKetId == item.Id).ToList();
                        foreach (var attachment in ListDinhKemCanXoa)
                        {
                            string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                            if (System.IO.File.Exists(fileDelete))
                                MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                        }
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().DeleteRange(ListDinhKemCanXoa);
                    }
                }

                _unitOfWork.Commit();
                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<string> DeleteListChiTiet(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request.Ids == null || !request.Ids.Any())
                    throw new Exception("Danh sách xóa không hợp lệ.");

                var now = DateTime.Now;
                var duAnIds = new HashSet<Guid>();

                foreach (var id in request.Ids)
                {
                    var plan = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Find(x => x.Id == id);

                    _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().Delete(plan);

                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>()
                        .GetAll(x => x.LienKetId == plan.Id).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().DeleteRange(ListDinhKemCanXoa);
                }

                _unitOfWork.Commit();
                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELKeHoachChiPhi_ChiTiet> GetDongKeHoachById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELKeHoachChiPhi_ChiTiet>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_KEHOACH_CHIPHI_CHITIET>().Find(x => x.Id == request.Id);
                var result = _mapper.Map<MODELKeHoachChiPhi_ChiTiet>(data);

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        //GET ALL FOR COMBOBOX - DÒNG KẾ HOẠCH
        public BaseResponse<List<MODELCombobox>> GetDongKeHoachForCombobox(GetDongKeHoachRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();

            var parameters = new[]
            {
                new SqlParameter("@iKeHoachId", request.KeHoachId),
            };

            var data = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DUAN_DONGKEHOACH_GetCombobox", parameters)
                    .ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value,
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }
    }
}
