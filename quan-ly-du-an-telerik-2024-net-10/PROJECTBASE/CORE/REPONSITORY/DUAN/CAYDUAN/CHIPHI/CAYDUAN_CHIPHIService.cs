using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.CAYDUAN.CHIPHI.Dtos;
using MODELS.DUAN.CAYDUAN.CHIPHI.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.DUAN.CAYDUAN.CHIPHI
{
    [RegisterClassAsTransient]
    public class CAYDUAN_CHIPHIService : ICAYDUAN_CHIPHIService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public CAYDUAN_CHIPHIService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<MODELCayDuAn_ChiPhiGetListPagingReponse> GetList(POSTCayDuAn_ChiPhiGetListPagingRequest request)
        {
            var response = new BaseResponse<MODELCayDuAn_ChiPhiGetListPagingReponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienThanhToan = new SqlParameter()
                {
                    ParameterName = "@oTongTienThanhToan",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iLoaiChiPhiId", request.LoaiChiPhiId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow,
                    iTongTienThanhToan
                };

                var result = _unitOfWork.GetRepository<MODELCayDuAn_ChiPhi>()
                    .ExcuteStoredProcedure("sp_DUAN_CAYDUAN_CHIPHI_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.ListTepDinhKem = GetListTepDinhKem(x.Id);
                        return x;
                    })
                    .ToList();

                var responseData = new MODELCayDuAn_ChiPhiGetListPagingReponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTienThanhToan = iTongTienThanhToan.Value.ToString();

                response.Data = responseData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Lấy thông tin id 
        public BaseResponse<MODELCayDuAn_ChiPhi> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELCayDuAn_ChiPhi>();
            try
            {
                var data = _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>()
                    .Find(x => x.Id == request.Id);

                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                var result = _mapper.Map<MODELCayDuAn_ChiPhi>(data);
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

        // thêm sửa thông tin
        public BaseResponse<POSTCayDuAn_ChiPhiRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTCayDuAn_ChiPhiRequest>();
            try
            {
                var result = new POSTCayDuAn_ChiPhiRequest();
                var data = _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTCayDuAn_ChiPhiRequest>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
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

        //INSERT
        public BaseResponse<MODELCayDuAn_ChiPhi> Insert(POSTCayDuAn_ChiPhiRequest request)
        {
            var response = new BaseResponse<MODELCayDuAn_ChiPhi>();
            try
            {
                var add = _mapper.Map<DUAN_CAYDUAN_CHIPHI>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.ThanhTien = request.DonGiaThucTe * request.SoLuong;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().Add(add);

                #region TỆP ĐÍNH KÈM
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "CAYDUAN_CHIPHI", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    var tepDinhKem = new DUAN_CAYDUAN_CHIPHI_DINHKEM();
                    tepDinhKem.Id = attachment.Id;
                    tepDinhKem.LienKetId = add.Id;
                    tepDinhKem.TenFile = attachment.TenFile;
                    tepDinhKem.TenMoRong = attachment.TenMoRong;
                    tepDinhKem.DoLon = attachment.DoLon.Value;
                    tepDinhKem.Url = attachment.Url;
                    _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI_DINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELCayDuAn_ChiPhi>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELCayDuAn_ChiPhi> Update(POSTCayDuAn_ChiPhiRequest request)
        {
            var response = new BaseResponse<MODELCayDuAn_ChiPhi>();
            try
            {
                var update = _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>()
                    .Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.ThanhTien = request.DonGiaThucTe * request.SoLuong;
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().Update(update);

                    #region TỆP ĐÍNH KÈM
                    var DinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI_DINHKEM>()
                        .GetAll(x => x.LienKetId == update.Id
                        && !DinhKemIds.Any(y => y == x.Id))
                        .ToList();

                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    var lstAttachment = new List<MODELTepDinhKem>();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "CAYDUAN_CHIPHI", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new DUAN_CAYDUAN_CHIPHI_DINHKEM();
                        tepDinhKem.Id = attachment.Id;
                        tepDinhKem.LienKetId = update.Id;
                        tepDinhKem.TenFile = attachment.TenFile;
                        tepDinhKem.TenMoRong = attachment.TenMoRong;
                        tepDinhKem.DoLon = attachment.DoLon.Value;
                        tepDinhKem.Url = attachment.Url;
                        _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI_DINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELCayDuAn_ChiPhi>(update);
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
                    var delete = _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.NgayXoa = DateTime.Now;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.IsDeleted = true;
                        _unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().Update(delete);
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

        #region PRIVATE FUNC
        List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_CAYDUAN_CHIPHI_DINHKEM>()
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
                })
                .ToList();
            return result;
        }
        #endregion
    }
}
