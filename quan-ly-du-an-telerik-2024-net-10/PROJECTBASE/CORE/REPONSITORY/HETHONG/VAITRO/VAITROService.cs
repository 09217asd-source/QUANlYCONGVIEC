using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.HETHONG.VAITRO.Dtos;
using MODELS.HETHONG.VAITRO.Requests;

namespace REPONSITORY.HETHONG.VAITRO
{
    [RegisterClassAsTransient]
    public class VAITROService : IVAITROService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public VAITROService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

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
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELVaiTro>().ExcuteStoredProcedure("sp_VaiTro_GetListPaging", parameters).ToList();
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

        //GET BY ID
        public BaseResponse<MODELVaiTro> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELVaiTro>();
            try
            {
                var result = new MODELVaiTro();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELVaiTro>(data);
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
        public BaseResponse<PostVaiTroRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostVaiTroRequest>();
            try
            {
                var result = new PostVaiTroRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostVaiTroRequest>(data);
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
        public BaseResponse<MODELVaiTro> Insert(PostVaiTroRequest request)
        {
            var response = new BaseResponse<MODELVaiTro>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.VAITRO>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELVaiTro>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELVaiTro> Update(PostVaiTroRequest request)
        {
            var response = new BaseResponse<MODELVaiTro>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELVaiTro>(update);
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
                // 13/12/2026 R1 (chủ dự án «Duyệt, làm R1»): vai trò hệ thống (VAITRO.IsSystemDefault — ADMIN, BAN_GIAM_DOC, KE_TOAN…) không xoá được,
                // chỉ sửa quyền bên trong. Danh sách khoá do SQL quyết (sp_HT_VaiTro_KiemKhoa, DOCUMENTS/HeThong/vaitro_r1_coso_13-12.sql).
                var khoa = _unitOfWork.GetRepository<VaiTroKhoaDong>().ExcuteStoredProcedure("sp_HT_VaiTro_KiemKhoa",
                    new SqlParameter("@iIds", string.Join(",", request.Ids ?? new List<Guid>())));
                if (khoa.Count > 0) throw new Exception("Không xoá được vai trò hệ thống: " + string.Join(", ", khoa.Select(x => x.TenGoi)) + ". Có thể sửa quyền bên trong vai trò.");
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(",", request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //COPY VAI TRO
        public BaseResponse<MODELVaiTro> InsertCopy(PostVaiTroSaoChepRequest request)
        {
            var response = new BaseResponse<MODELVaiTro>();
            try
            {
                var banGoc = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == request.Id);
                if (banGoc == null)
                {
                    response.Error = true;
                    response.Message = "Không tìm thấy tên vai trò cần sao chép";
                    return response;
                }
                var newId = Guid.NewGuid();
                var banSao = new ENTITIES.DBContent.VAITRO
                {
                    Id = newId,
                    TenGoi = banGoc.TenGoi + " (copy)",
                    NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                    NgayTao = DateTime.Now,
                    NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                    NgaySua = DateTime.Now,
                    IsActived = banGoc.IsActived
                };
                _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Add(banSao);
                #region LƯU PHÂN QUYỀN CỦA BẢN SAO VAI TRÒ
                var danhSachPhanquyen_banGoc = _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>()
                            .GetAll()
                            .Where(x => x.VaiTroId == banGoc.Id)
                            .ToList();
                foreach (var phanQuyen in danhSachPhanquyen_banGoc)
                {
                    var banSaoPhanQuyen = new ENTITIES.DBContent.PHANQUYEN
                    {
                        Id = Guid.NewGuid(),
                        VaiTroId = banSao.Id,
                        ControllerName = phanQuyen.ControllerName,
                        IsXem = phanQuyen.IsXem,
                        IsThem = phanQuyen.IsThem,
                        IsCapNhat = phanQuyen.IsCapNhat,
                        IsXoa = phanQuyen.IsXoa,
                        IsDuyet = phanQuyen.IsDuyet,
                        IsThongKe = phanQuyen.IsThongKe
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>().Add(banSaoPhanQuyen);
                }
                #endregion
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELVaiTro>(banSao);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().GetAll(x => x.IsDeleted == false).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }

        //GET LIST PHÂN QUYỀN VAI TRÒ
        public BaseResponse<List<MODELVaiTro_PhanQuyen>> GetListPhanQuyenVaiTro(GetListPhanQuyenVaiTroRequest request)
        {
            var response = new BaseResponse<List<MODELVaiTro_PhanQuyen>>();
            try
            {
                var parameters = new[]
                {
                     new SqlParameter("@NhomId", request.NhomId),
                     new SqlParameter("@VaiTroId", request.VaiTroId),
                };

                response.Data = _unitOfWork.GetRepository<MODELVaiTro_PhanQuyen>().ExcuteStoredProcedure("sp_TaiKhoan_LayDanhSachPhanQuyen", parameters).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //POST PHÂN QUYỀN VAI TRÒ
        public BaseResponse<MODELVaiTro_PhanQuyen> PostPhanQuyenVaiTro(PostPhanQuyenVaiTroRequest request)
        {
            var response = new BaseResponse<MODELVaiTro_PhanQuyen>();
            try
            {
                var resultUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>().Find(x => x.Id == request.Id);
                // 06/12/2026: không có Id (màn chưa có dòng lúc mở, hoặc hai người/hai tab cùng phân quyền một vai trò) → tìm theo
                // vai trò × màn và CẬP NHẬT dòng đó thay vì thêm dòng thứ hai. DB có ràng buộc duy nhất UX_PHANQUYEN_VaiTro_Controller
                // (DOCUMENTS/HeThong/phanquyen_rangbuoc_duynhat_06-12.sql) — trước đây chỗ này sinh 23 cặp trùng trên PROD.
                if (resultUpdate == null && request.VaiTroId.HasValue && !string.IsNullOrWhiteSpace(request.ControllerName))
                    resultUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>().Find(x => x.VaiTroId == request.VaiTroId && x.ControllerName == request.ControllerName);
                if (resultUpdate == null)
                {
                    request.Id = Guid.NewGuid();
                    var add = _mapper.Map<ENTITIES.DBContent.PHANQUYEN>(request);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>().Add(add);
                    _unitOfWork.Commit();
                    response.Data = _mapper.Map<MODELVaiTro_PhanQuyen>(add);
                }
                else
                {
                    resultUpdate.IsCapNhat = request.IsCapNhat;
                    resultUpdate.IsDuyet = request.IsDuyet;
                    resultUpdate.IsThem = request.IsThem;
                    resultUpdate.IsThongKe = request.IsThongKe;
                    resultUpdate.IsXem = request.IsXem;
                    resultUpdate.IsXoa = request.IsXoa;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.PHANQUYEN>().Update(resultUpdate);
                    _unitOfWork.Commit();
                    response.Data = _mapper.Map<MODELVaiTro_PhanQuyen>(resultUpdate);
                }
            }
            catch (Exception ex) when ((ex.InnerException?.Message ?? ex.Message).Contains("UX_PHANQUYEN_VaiTro_Controller"))
            {
                response.Error = true;
                response.Message = "Chức năng này vừa được người khác phân quyền cùng lúc. Tải lại màn Phân quyền rồi lưu lại.";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
    }
    // 13/12/2026 R1: dòng trả về của sp_HT_VaiTro_KiemKhoa (vai trò hệ thống không xoá được)
    public class VaiTroKhoaDong { public string? TenGoi { get; set; } }
}
