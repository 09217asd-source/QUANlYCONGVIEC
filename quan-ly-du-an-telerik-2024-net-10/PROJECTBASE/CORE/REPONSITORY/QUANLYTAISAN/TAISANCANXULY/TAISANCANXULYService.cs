using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Dtos;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.QUANLYTAISAN.TAISANCANXULY
{
    [RegisterClassAsTransient]
    public class TAISANCANXULYService : ITAISANCANXULYService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public TAISANCANXULYService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        // lấy danh sách
        public BaseResponse<GetListPagingResponse> GetList(POSTTaiSanCanXuLyGetListPagingRequest request)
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
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iLoaiXuLyId", request.LoaiXuLyId.HasValue ? request.LoaiXuLyId : DBNull.Value),
                    new SqlParameter("@iTinhTrangId", request.TinhTrangId.HasValue ? request.TinhTrangId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELTaiSanCanXuLyGetListPaging>()
                    .ExcuteStoredProcedure("sp_TAISAN_TAISANCANXULY_GetListPaging", parameters)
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

        // Lấy thông tin id 
        public BaseResponse<MODELTaiSanCanXuLy> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELTaiSanCanXuLy>();
            try
            {
                var data = _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>()
                    .Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                var result = _mapper.Map<MODELTaiSanCanXuLy>(data);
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
        public BaseResponse<POSTTaiSanCanXuLyRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTTaiSanCanXuLyRequest>();
            try
            {
                var result = new POSTTaiSanCanXuLyRequest();
                var data = _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTTaiSanCanXuLyRequest>(data);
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
        public BaseResponse<MODELTaiSanCanXuLy> Insert(POSTTaiSanCanXuLyRequest request)
        {
            var response = new BaseResponse<MODELTaiSanCanXuLy>();
            try
            {
                var add = _mapper.Map<TAISAN_TAISANCANXULY>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                if (request.TinhTrangId == 3)
                {
                    add.NgayXuLy = DateTime.Now;
                }
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Add(add);

                #region TỆP ĐÍNH KÈM
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "TAISANCANXULY", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    TAISAN_TAISANCANXULY_TEPDINHKEM tepDinhKem = new TAISAN_TAISANCANXULY_TEPDINHKEM();
                    tepDinhKem.Id = attachment.Id;
                    tepDinhKem.LienKetId = add.Id;
                    tepDinhKem.TenFile = attachment.TenFile;
                    tepDinhKem.TenMoRong = attachment.TenMoRong;
                    tepDinhKem.DoLon = attachment.DoLon.Value;
                    tepDinhKem.Url = attachment.Url;
                    _unitOfWork.GetRepository<TAISAN_TAISANCANXULY_TEPDINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELTaiSanCanXuLy>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELTaiSanCanXuLy> Update(POSTTaiSanCanXuLyRequest request)
        {
            var response = new BaseResponse<MODELTaiSanCanXuLy>();
            try
            {
                var update = _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    if (request.TinhTrangId == 3)
                    {
                        update.NgayXuLy = DateTime.Now;
                    }
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Update(update);

                    #region Update danh sách tài liệu đính kèm
                    var DinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<TAISAN_TAISANCANXULY_TEPDINHKEM>()
                        .GetAll(x => x.LienKetId == update.Id
                        && !DinhKemIds.Any(y => y == x.Id))
                        .ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<TAISAN_TAISANCANXULY_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "TAISANCANXULY", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        TAISAN_TAISANCANXULY_TEPDINHKEM tepDinhKem = new TAISAN_TAISANCANXULY_TEPDINHKEM();
                        tepDinhKem.Id = attachment.Id;
                        tepDinhKem.LienKetId = update.Id;
                        tepDinhKem.TenFile = attachment.TenFile;
                        tepDinhKem.TenMoRong = attachment.TenMoRong;
                        tepDinhKem.DoLon = attachment.DoLon.Value;
                        tepDinhKem.Url = attachment.Url;
                        _unitOfWork.GetRepository<TAISAN_TAISANCANXULY_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELTaiSanCanXuLy>(update);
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
                    var delete = _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().Update(delete);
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

        #region DANHMUC FUNC
        public BaseResponse<List<MODELCombobox>> GetAllLoaiXuLyForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<DM_LOAIXULY>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        #endregion

        #region PRIVATE FUNC
        List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.TAISAN_TAISANCANXULY_TEPDINHKEM>()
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
