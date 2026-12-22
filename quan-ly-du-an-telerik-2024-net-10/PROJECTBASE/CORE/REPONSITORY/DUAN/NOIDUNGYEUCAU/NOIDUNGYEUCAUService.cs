using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.NOIDUNGYEUCAU.Dtos;
using MODELS.DUAN.NOIDUNGYEUCAU.Requests;

namespace REPONSITORY.DUAN.NOIDUNGYEUCAU
{
    [RegisterClassAsTransient]
    public class NOIDUNGYEUCAUService : INOIDUNGYEUCAUService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public NOIDUNGYEUCAUService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<GetListNoiDungYeuCauResponse> GetList(GetListNoiDungYeuCauRequest request)
        {
            var response = new BaseResponse<GetListNoiDungYeuCauResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };
                SqlParameter oTong = new SqlParameter("@oTong", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };
                SqlParameter oHoanThanh = new SqlParameter("@oHoanThanh", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };
                SqlParameter oDaPublish = new SqlParameter("@oDaPublish", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };
                SqlParameter oDaXuLy = new SqlParameter("@oDaXuLy", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };
                SqlParameter oDangThucHien = new SqlParameter("@oDangThucHien", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };
                SqlParameter oLoi = new SqlParameter("@oLoi", System.Data.SqlDbType.Int) { Direction = System.Data.ParameterDirection.Output };

                var parameters = new[]
                {
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTinhTrangId", request.TinhTrangId),
                    new SqlParameter("@iDoUuTienId", request.DoUuTienId),
                    new SqlParameter("@iNguoiThucHienId", request.NguoiThucHienId),

                    iTotalRow,
                    oTong,
                    oHoanThanh,
                    oDaPublish,
                    oDaXuLy,
                    oDangThucHien,
                    oLoi
                };

                var result = _unitOfWork.GetRepository<ModelNoiDungYeuCauGetListPaging>().ExcuteStoredProcedure("sp_DUAN_NOIDUNGYEUCAU_GetListPaging", parameters).ToList();
                GetListNoiDungYeuCauResponse responseData = new GetListNoiDungYeuCauResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.Tong = oTong.Value != DBNull.Value ? Convert.ToInt32(oTong.Value) : 0;
                responseData.HoanThanh = oHoanThanh.Value != DBNull.Value ? Convert.ToInt32(oHoanThanh.Value) : 0;
                responseData.DaPulish = oDaPublish.Value != DBNull.Value ? Convert.ToInt32(oDaPublish.Value) : 0;
                responseData.DaXuLy = oDaXuLy.Value != DBNull.Value ? Convert.ToInt32(oDaXuLy.Value) : 0;
                responseData.DangThucHien = oDangThucHien.Value != DBNull.Value ? Convert.ToInt32(oDangThucHien.Value) : 0;
                responseData.Loi = oLoi.Value != DBNull.Value ? Convert.ToInt32(oLoi.Value) : 0;

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY ID
        public BaseResponse<ModelNoiDungYeuCau> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<ModelNoiDungYeuCau>();
            try
            {
                var result = new ModelNoiDungYeuCau();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                result = _mapper.Map<ModelNoiDungYeuCau>(data);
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

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostNoiDungYeuCauRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostNoiDungYeuCauRequest>();
            try
            {
                var result = new PostNoiDungYeuCauRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NgayYeuCau = DateTime.Now;
                    result.DoUuTienId = 2;
                }
                else
                {
                    result = _mapper.Map<PostNoiDungYeuCauRequest>(data);
                    result.IsEdit = true;
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.NguoiThucHiens = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>()
                        .GetAll(x => x.YeuCauId == result.Id && !x.IsDeleted)
                        .Select(x => x.NguoiThucHienId)
                        .ToList();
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
        public BaseResponse<ModelNoiDungYeuCau> Insert(PostNoiDungYeuCauRequest request)
        {
            var response = new BaseResponse<ModelNoiDungYeuCau>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Add(add);

                #region Thêm người thực hiện
                if (request.NguoiThucHiens != null && request.NguoiThucHiens.Any())
                {
                    foreach (var item in request.NguoiThucHiens.Where(x => x != Guid.Empty))
                    {
                        var nth = new ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN
                        {
                            Id = Guid.NewGuid(),
                            YeuCauId = add.Id,
                            NguoiThucHienId = item,
                            NgayTao = DateTime.Now,
                            NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                            NgaySua = DateTime.Now,
                            NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                            IsDeleted = false
                        };

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>().Add(nth);
                    }
                }
                #endregion

                #region Thêm tài liệu đính kèm
                var dinhKemIds = System.Text.Json.JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                List<MODELTepDinhKem> lstAttachment = [];
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "NOIDUNGYEUCAU", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    var tepDinhKem = new ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM
                    {
                        Id = attachment.Id,
                        LienKetId = add.Id,
                        TenFile = attachment.TenFile,
                        TenMoRong = attachment.TenMoRong,
                        DoLon = attachment.DoLon.Value,
                        Url = attachment.Url
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<ModelNoiDungYeuCau>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<ModelNoiDungYeuCau> Update(PostNoiDungYeuCauRequest request)
        {
            var response = new BaseResponse<ModelNoiDungYeuCau>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Update(update);

                #region Cập nhật người thực hiện
                var incomingIds = request.NguoiThucHiens?
                    .Where(x => x != Guid.Empty)
                    .Distinct()
                    .ToList() ?? new List<Guid>();

                var existingNth = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>().GetAll(x => x.YeuCauId == update.Id && !x.IsDeleted).ToList();

                // Xóa nhân sự không còn trong danh sách mới
                var toDelete = existingNth.Where(x => !incomingIds.Contains(x.NguoiThucHienId)).ToList();
                foreach (var item in toDelete)
                {
                    item.IsDeleted = true;
                    item.NgayXoa = DateTime.Now;
                    item.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>().Update(item);
                }

                // Thêm nhân sự mới chưa tồn tại
                var existingIds = existingNth.Select(x => x.NguoiThucHienId).ToList();
                var toAddIds = incomingIds.Where(id => !existingIds.Contains(id)).ToList();
                foreach (var id in toAddIds)
                {
                    var nth = new ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN
                    {
                        Id = Guid.NewGuid(),
                        YeuCauId = update.Id,
                        NguoiThucHienId = id,
                        NgayTao = DateTime.Now,
                        NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                        NgaySua = DateTime.Now,
                        NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>().Add(nth);
                }
                #endregion

                #region Thêm tài liệu đính kèm
                var dinhKemIds = System.Text.Json.JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
                    && !dinhKemIds.Any(y => y == x.Id)).ToList();
                foreach (var attachment in ListDinhKemCanXoa)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                    if (System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                List<MODELTepDinhKem> lstAttachment = new();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "NOIDUNGYEUCAU", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM tepDinhKem = new()
                    {
                        Id = attachment.Id,
                        LienKetId = update.Id,
                        TenFile = attachment.TenFile,
                        TenMoRong = attachment.TenMoRong,
                        DoLon = attachment.DoLon.Value,
                        Url = attachment.Url
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<ModelNoiDungYeuCau>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Update(delete);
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

        #region Hỗ trợ
        public BaseResponse<List<MODELCombobox>> GetAllPhanHeForCombobox(GetAllPhanHeForAutoCompleteRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>()
                .GetAll(
                    x => !x.IsDeleted && (!request.DuAnId.HasValue || x.DuAnId == request.DuAnId.Value)
                ).Select(x => x.PhanHe)
                .Distinct()
                .Where(x => !(string.IsNullOrEmpty(x) || string.IsNullOrWhiteSpace(x)))
                .OrderBy(x => x)
                .ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x,
                Value = x
            }).ToList();

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllDoUuTienForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_DOUUTIENNOIDUNGYEUCAU>().GetAll().OrderBy(x => x.Id).ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).ToList();

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllTinhTrangForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_TINHTRANGNOIDUNGYEUCAU>().GetAll().OrderBy(x => x.Id).ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).ToList();

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllPhongBanForCombobox(GetAllPhanHeForAutoCompleteRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>()
                .GetAll(
                    x => !x.IsDeleted && (!request.DuAnId.HasValue || x.DuAnId == request.DuAnId.Value)
                ).Select(x => x.PhongBan)
                .Distinct()
                .Where(x => !(string.IsNullOrEmpty(x) || string.IsNullOrWhiteSpace(x)))
                .OrderBy(x => x)
                .ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x,
                Value = x
            }).ToList();

            return response;
        }

        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }

        #endregion
    }
}
