using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYVANBAN.Dtos;
using MODELS.DUAN.QUANLYVANBAN.Requests;
using System.Text.Json;
namespace REPONSITORY.DUAN.QUANLYVANBAN
{
    [RegisterClassAsTransient]
    public class QUANLYVANBANService : IQUANLYVANBANService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public QUANLYVANBANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(PostQuanLyVanBanGetlistPagingRequests request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            var store = request.LoaiVanBanId == Guid.Parse("6E756695-6051-4FB1-8168-78A522D42502") ? "sp_DUAN_QUANLYVANBANDI_GetListPaging" : "sp_DUAN_QUANLYVANBANDEN_GetListPaging";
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
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : Guid.Empty),
                new SqlParameter("@iLoaiVanBanId", request.LoaiVanBanId ?? Guid.Empty),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELQuanLyVanBan>().ExcuteStoredProcedure(store, parameters).ToList();
                foreach (var item in result)
                {
                    item.VanBanDinhKem = GetListTepDinhKem(item.Id);
                }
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
        public BaseResponse<PostQuanLyVanBanRequests> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyVanBanRequests>();
            try
            {
                var result = new PostQuanLyVanBanRequests();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>()
                    .Find(x => x.Id == request.Id && !x.isDeleted);
                if (data is null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }
                else
                {
                    result = _mapper.Map<PostQuanLyVanBanRequests>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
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
        public BaseResponse<PostQuanLyVanBanRequests> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyVanBanRequests>();
            try
            {
                var result = new PostQuanLyVanBanRequests();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostQuanLyVanBanRequests>(data);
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
        public BaseResponse<MODELQuanLyVanBan> Insert(PostQuanLyVanBanRequests request)
        {
            var response = new BaseResponse<MODELQuanLyVanBan>();
            try
            {
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>()
                    .Find(x => x.Id != request.Id && x.SoVanBan == request.SoVanBan && !x.isDeleted);
                if (isExist is not null)
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }
                if (request.LoaiVanBanId == Guid.Parse("6E756695-6051-4FB1-8168-78A522D42502") && request.NgayPhatHanh is null)
                {
                    throw new Exception("Ngày phát hành bắt buộc nhập");
                }
                if (request.LoaiVanBanId == Guid.Parse("AC3387FC-CD45-4AE6-8EB4-FE5EFAECED9A") && request.NgayNhan is null)
                {
                    throw new Exception("Ngày nhận bắt buộc nhập");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYVANBAN>(request);
                add.Id = Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Add(add);
                #region Thêm tài liệu đính kèm

                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYVANBAN", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM
                        {
                            Id = attachment.Id,
                            LienKetQLVBId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion
                    _unitOfWork.Commit();
                }
                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELQuanLyVanBan>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuanLyVanBan> Update(PostQuanLyVanBanRequests request)
        {
            var response = new BaseResponse<MODELQuanLyVanBan>();
            try
            {
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>()
                    .Find(x => x.Id != request.Id && x.SoVanBan == request.SoVanBan && !x.isDeleted);
                if (isExist is not null)
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }
                if (request.LoaiVanBanId == Guid.Parse("6E756695-6051-4FB1-8168-78A522D42502") && request.NgayPhatHanh is null)
                {
                    throw new Exception("Ngày phát hành bắt buộc nhập");
                }
                if (request.LoaiVanBanId == Guid.Parse("AC3387FC-CD45-4AE6-8EB4-FE5EFAECED9A") && request.NgayNhan is null)
                {
                    throw new Exception("Ngày nhận bắt buộc nhập");
                }
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Find(x => x.Id == request.Id);
                if (update is not null)
                {


                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM>().GetAll(x => x.LienKetQLVBId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYVANBAN", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetQLVBId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanLyVanBan>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Find(x => x.Id == request.Id);
                if (delete is not null)
                {
                    delete.isDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Find(x => x.Id == id);
                    if (delete is not null)
                    {
                        delete.isDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN>().Update(delete);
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
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYVANBAN_TEPDINHKEM>().GetAll(x => x.LienKetQLVBId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }
        public BaseResponse<List<MODELCombobox>> Getallforcombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIVANBAN>().GetAll(x => x.IsDeleted == false).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();
            return response;
        }

        // ===================== LUÂN CHUYỂN / XỬ LÝ VĂN BẢN =====================
        private Guid? CurrentUserId()
        {
            var v = _contextAccessor.HttpContext?.User?.Claims?.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            return Guid.TryParse(v, out var g) ? g : (Guid?)null;
        }

        public BaseResponse<string> ChuyenVanBan(PostVanBanChuyenRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@VanBanId", request.VanBanId),
                    new SqlParameter("@NguoiGuiId", (object?)CurrentUserId() ?? DBNull.Value),
                    new SqlParameter("@NguoiNhanId", (object?)request.NguoiNhanId ?? DBNull.Value),
                    new SqlParameter("@NoiDungChuyen", (object?)request.NoiDungChuyen ?? DBNull.Value),
                    new SqlParameter("@NguoiTao", (object?)(_contextAccessor.HttpContext?.User?.Identity?.Name) ?? DBNull.Value),
                };
                _unitOfWork.GetRepository<MODELVanBanLuanChuyen>().ExcuteStoredProcedure("sp_VanBan_LuanChuyen_Insert", parameters).ToList();
                response.Data = "OK";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELVanBanLuanChuyen>> GetLuanChuyen(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELVanBanLuanChuyen>>();
            try
            {
                var parameters = new[] { new SqlParameter("@VanBanId", request.Id ?? Guid.Empty) };
                response.Data = _unitOfWork.GetRepository<MODELVanBanLuanChuyen>().ExcuteStoredProcedure("sp_VanBan_LuanChuyen_GetList", parameters).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> CapNhatLuanChuyen(PostVanBanCapNhatLuanChuyenRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@Id", request.Id),
                    new SqlParameter("@TrangThai", request.TrangThai),
                    new SqlParameter("@YKienXuLy", (object?)request.YKienXuLy ?? DBNull.Value),
                };
                _unitOfWork.GetRepository<MODELVanBanLuanChuyen>().ExcuteStoredProcedure("sp_VanBan_LuanChuyen_CapNhat", parameters).ToList();
                response.Data = "OK";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
