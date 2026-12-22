using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.DANHMUC.QUANLYDENGHITHANHTOAN.CHITIET
{
    [RegisterClassAsTransient]
    public class QUANLYDENGHITHANHTOAN_CHITIETService : IQUANLYDENGHITHANHTOAN_CHITIETService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public QUANLYDENGHITHANHTOAN_CHITIETService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(PostDeNghiThanhToanChiTietGetListPagingRequest request)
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
                    new SqlParameter("@iQuanLyTamUngId", request.QuanLyTamUngId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELDeNghiThanhToanChiTiet>()
                    .ExcuteStoredProcedure("sp_DM_QUANLYDENGHITHANHTOAN_CHITIET_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.ListTepDinhKem = GetListTepDinhKem(x.Id);
                        x.IsEdit = true;
                        return x;
                    })
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //INSERT
        public BaseResponse<MODELDeNghiThanhToanChiTiet> Insert(PostDeNghiThanhToanChiTietRequest request)
        {
            var response = new BaseResponse<MODELDeNghiThanhToanChiTiet>();
            try
            {
                var add = _mapper.Map<DM_QUANLYDENGHITHANHTOAN_CHITIET>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN_CHITIET>().Add(add);

                // TỆP ĐÍNH KÈM
                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QuanLyDeNghiThanhToan_ChiTiet", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>().Add(tepDinhKem);
                    }
                }

                var deNghiThanhToan = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Find(x => x.Id == add.QuanLyDeNghiThanhToanId);
                if (deNghiThanhToan != null)
                {
                    deNghiThanhToan.SoTienThanhToan += add.ThanhTien;
                    deNghiThanhToan.NgaySua = DateTime.Now;
                    deNghiThanhToan.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Update(deNghiThanhToan);
                }

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELDeNghiThanhToanChiTiet>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELDeNghiThanhToanChiTiet> Update(PostDeNghiThanhToanChiTietRequest request)
        {
            var response = new BaseResponse<MODELDeNghiThanhToanChiTiet>();
            try
            {
                var update = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN_CHITIET>()
                    .Find(x => x.Id == request.Id);
                if (update != null)
                {
                    var thanhTienCu = update.ThanhTien;
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN_CHITIET>().Update(update);


                    // TỆP ĐÍNH KÈM
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>().GetAll(x => x.LienKetId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QuanLyDeNghiThanhToan_ChiTiet", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>().Add(tepDinhKem);
                    }

                    var deNghiThanhToan = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Find(x => x.Id == update.QuanLyDeNghiThanhToanId);
                    if (deNghiThanhToan != null)
                    {
                        deNghiThanhToan.SoTienThanhToan = deNghiThanhToan.SoTienThanhToan - thanhTienCu + update.ThanhTien;
                        deNghiThanhToan.NgaySua = DateTime.Now;
                        deNghiThanhToan.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Update(deNghiThanhToan);
                    }

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELDeNghiThanhToanChiTiet>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN_CHITIET>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.NgayXoa = DateTime.Now;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.IsDeleted = true;
                        _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN_CHITIET>().Update(delete);

                        var deNghiThanhToan = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Find(x => x.Id == delete.QuanLyDeNghiThanhToanId);
                        if (deNghiThanhToan != null)
                        {
                            deNghiThanhToan.SoTienThanhToan -= delete.ThanhTien;
                            deNghiThanhToan.NgaySua = DateTime.Now;
                            deNghiThanhToan.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Update(deNghiThanhToan);
                        }
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #region HÀM HỖ TRỢ
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>()
                .GetAll(x => x.LienKetId == Id)
                .Select(x => new MODELTepDinhKem
                {
                    Id = x.Id,
                    DoLon = x.DoLon,
                    LienKetId = x.LienKetId,
                    TenFile = x.TenFile,
                    TenMoRong = x.TenMoRong,
                    Url = x.Url,
                    TenTapTinFull = x.TenFile + x.TenMoRong
                }).ToList();
            return result;
        }
        #endregion
    }
}
