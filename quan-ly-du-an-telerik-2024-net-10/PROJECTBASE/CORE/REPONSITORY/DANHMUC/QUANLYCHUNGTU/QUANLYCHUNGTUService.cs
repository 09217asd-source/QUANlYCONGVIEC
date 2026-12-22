using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Dtos;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using System.Text.Json;

namespace REPONSITORY.DANHMUC.QUANLYCHUNGTU
{
    [RegisterClassAsTransient]
    public class QUANLYCHUNGTUService : IQUANLYCHUNGTUService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public QUANLYCHUNGTUService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(GetListQuanLyChungTuRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                new SqlParameter("@iTuNgay", request.TuNgay),
                new SqlParameter("@iDenNgay", request.DenNgay),
                new SqlParameter("@iLoaiChungTuId", request.LoaiChungTuId ?? (object)DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELQuanLyChungTu>().ExcuteStoredProcedure("sp_DM_QUANLYCHUNGTU_GetListPaging", parameters).ToList();
                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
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
        public BaseResponse<MODELQuanLyChungTu> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChungTu>();
            try
            {
                var result = new MODELQuanLyChungTu();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>()
                    .Find(x => x.Id == request.Id && !x.isDeleted);
                if (data is null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }
                else
                {
                    result = _mapper.Map<MODELQuanLyChungTu>(data);
                    result.ListTepDinhKemChungTu = GetListTepDinhKem(result.Id);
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

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostQuanLyChungTuRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyChungTuRequest>();
            try
            {
                var result = new PostQuanLyChungTuRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostQuanLyChungTuRequest>(data);
                    result.IsEdit = true;
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    //result.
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
        public BaseResponse<MODELQuanLyChungTu> Insert(PostQuanLyChungTuRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChungTu>();
            try
            {
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>()
                    .Find(x => x.Id != request.Id && x.SoChungTu == request.SoChungTu && !x.isDeleted);
                if (isExist is not null)
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }
                var add = _mapper.Map<ENTITIES.DBContent.DM_QUANLYCHUNGTU>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Add(add);
                #region Thêm tài liệu đính kèm

                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYCHUNGTU", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM
                        {
                            Id = attachment.Id,
                            LienKetChungTuId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion
                    _unitOfWork.Commit();
                }
                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELQuanLyChungTu>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuanLyChungTu> Update(PostQuanLyChungTuRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChungTu>();
            try
            {
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>()
                    .Find(x => x.Id != request.Id && x.SoChungTu == request.SoChungTu && !x.isDeleted);
                if (isExist is not null)
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Find(x => x.Id == request.Id);
                var loaiChungTuId = update.LoaiChungTuId;
                if (update is not null)
                {


                    _mapper.Map(request, update);

                    update.LoaiChungTuId = loaiChungTuId;
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM>().GetAll(x => x.LienKetChungTuId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYCHUNGTU", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetChungTuId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanLyChungTu>(update);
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

        //DELETE
        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Find(x => x.Id == request.Id);
                if (delete is not null)
                {
                    delete.isDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Update(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Find(x => x.Id == id);
                    if (delete is not null)
                    {
                        delete.isDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(',', request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_TEPDINHKEM>().GetAll(x => x.LienKetChungTuId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }
        public BaseResponse<List<MODELCombobox>> Getallforcombobox_Loaichungtu(GetListQuanLyChungTuRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU_LOAICHUNGTU>().GetAll().ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.LoaiChungTu,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> Getallforcombobox_ChungTu(GetListQuanLyChungTuRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCHUNGTU>().GetAll(x => x.isDeleted == false && x.isActived && (request.LoaiChungTuId == null || (request.LoaiChungTuId.Value > 0 && x.LoaiChungTuId == request.LoaiChungTuId))).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.SoChungTu,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();
            return response;
        }
    }
}