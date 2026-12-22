using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.PHONGBAN.Dtos;
using MODELS.DANHMUC.PHONGBAN.Requests;
using MODELS.DANHMUC.PHUONGXA.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG.TAIKHOAN.Requests;


namespace REPONSITORY.DANHMUC.PHONGBAN
{
    [RegisterClassAsTransient]
    public class PHONGBANService : IPHONGBANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        private ENCRYPT.IEncryptDecrypt _enc;
        private Microsoft.Extensions.Configuration.IConfiguration _config;

        public PHONGBANService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            ENCRYPT.IEncryptDecrypt enc,
            Microsoft.Extensions.Configuration.IConfiguration config
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _enc = enc;
            _config = config;
        }

        // 03/12/2026 — ràng buộc + xoá tạm + phục hồi + lịch sử (SQL: DOCUMENTS/NhanSu/QuanLyNhanh/phongban_rangbuoc_phuchoi_03-12.sql)
        private string Nguoi => (_contextAccessor.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private List<List<Dictionary<string, object?>>> Goi(string ten, params (string, object?)[] p)
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand(ten, cn) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g == null ? DBNull.Value : g is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : g);
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                all.Add(ds);
            } while (rd.NextResult());
            return all;
        }
        private void KiemTra(Guid? id, PostPhongBanRequest r) =>
            Goi("dbo.sp_DM_PHONGBAN_KiemTra", ("@iId", id), ("@iDonViId", r.DonViId), ("@iMa", r.Ma), ("@iTenGoi", r.TenGoi), ("@iIsActived", r.IsActived), ("@iSoLuongDinhBien", r.SoLuongDinhBien));
        private BaseResponse<object> KQ(Func<object?> f)
        {
            var res = new BaseResponse<object>();
            try { res.Data = f(); } catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
        public BaseResponse<object> RangBuoc(GetByIdRequest r) => KQ(() => Goi("dbo.sp_DM_PHONGBAN_RangBuoc", ("@iId", r.Id))[0]);
        public BaseResponse<object> PhucHoi(GetByIdRequest r) => KQ(() => Goi("dbo.sp_DM_PHONGBAN_PhucHoi", ("@iUserName", Nguoi), ("@iId", r.Id))[0].FirstOrDefault());
        public BaseResponse<object> LichSu(Guid? id, Guid? donViId) => KQ(() => { var a = Goi("dbo.sp_DM_PHONGBAN_LichSu", ("@iId", id), ("@iDonViId", donViId)); return new { LichSu = a[0], DaXoa = a.Count > 1 ? a[1] : new() }; });
        public BaseResponse<object> PhucHoiLS(long lsId) => KQ(() => Goi("dbo.sp_DM_PHONGBAN_PhucHoiLS", ("@iUserName", Nguoi), ("@iLsId", lsId))[0].FirstOrDefault());

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(GetListPhongBanRequest request)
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
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iDonViId", request.DonViId.HasValue ? request.DonViId : Guid.Empty),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELPhongBan>().ExcuteStoredProcedure("sp_DM_PHONGBAN_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELPhongBan> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPhongBan>();
            try
            {
                var result = new MODELPhongBan();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELPhongBan>(data);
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
        public BaseResponse<PostPhongBanRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhongBanRequest>();
            try
            {
                var result = new PostPhongBanRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostPhongBanRequest>(data);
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
        public BaseResponse<MODELPhongBan> Insert(PostPhongBanRequest request)
        {
            var response = new BaseResponse<MODELPhongBan>();
            try
            {
                KiemTra(null, request);
                var add = _mapper.Map<ENTITIES.DBContent.DM_PHONGBAN>(request);
                if (add.Id == Guid.Empty) add.Id = Guid.NewGuid();   // 03/12: thêm từ tab Cập nhật phòng ban (không qua get-by-post)
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Add(add);
                _unitOfWork.Commit();
                Goi("dbo.sp_DM_PHONGBAN_GhiLS", ("@iUserName", Nguoi), ("@iId", add.Id), ("@iHanhDong", "THEM"), ("@iGhiChu", null));

                response.Data = _mapper.Map<MODELPhongBan>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELPhongBan> Update(PostPhongBanRequest request)
        {
            var response = new BaseResponse<MODELPhongBan>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    KiemTra(request.Id, request);
                    Goi("dbo.sp_DM_PHONGBAN_GhiLS", ("@iUserName", Nguoi), ("@iId", request.Id), ("@iHanhDong", "SUA"), ("@iGhiChu", null));
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELPhongBan>(update);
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
                // xoá tạm qua SP: chỉ khi không còn dữ liệu liên quan; ghi lịch sử → phục hồi được
                Goi("dbo.sp_DM_PHONGBAN_Xoa", ("@iUserName", Nguoi), ("@iId", request.Id));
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
                // từng phòng qua SP (ràng buộc + lịch sử); phòng còn dữ liệu liên quan → báo lỗi, phòng đã xoá trước đó vẫn giữ
                var loi = new List<string>(); var xong = new List<string>();
                foreach (var id in request.Ids)
                {
                    try { Goi("dbo.sp_DM_PHONGBAN_Xoa", ("@iUserName", Nguoi), ("@iId", id)); xong.Add(id.ToString()); }
                    catch (SqlException ex) { loi.Add(ex.Message); }
                }
                if (loi.Count > 0) throw new Exception((xong.Count > 0 ? "Đã xoá " + xong.Count + " phòng ban. " : "") + string.Join(" ", loi));
                response.Data = String.Join(',', xong);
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
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>()
                .GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }

        //GET ALL FOR COMBOBOX GROUP THEO DON VI
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox_GroupDonVi(GetAllPhongBanRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request?.DonViId.HasValue == true && request.DonViId.Value != Guid.Empty ? (object)request.DonViId.Value : DBNull.Value)
                };

                var data = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_PHONGBAN_GetAllForCombobox", parameters)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = x.Text,
                    Value = x.Value,
                    Parent = string.IsNullOrWhiteSpace(x.Parent) ? "" : x.Parent
                }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        //GET ALL FOR COMBOBOX WITH DONVI
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxWithDonVi(GetAllPhongBanRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            // 04/12: FE gửi Guid.Empty khi «tất cả đơn vị» → trước đây trả danh sách RỖNG; nay coi như không lọc đơn vị
            var dvLoc = request.DonViId.HasValue && request.DonViId.Value != Guid.Empty ? request.DonViId : null;
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>()
                .GetAll(x => x.IsActived == true && x.IsDeleted == false && (dvLoc == null || x.DonViId == dvLoc)).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxWithCaNhan(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();

            try
            {


                var parameters = new[]
                {
                    new SqlParameter("@iUserName", _contextAccessor.HttpContext.User.Identity.Name)
                };

                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_PHONGBAN_GetByNguoiQuanLy_UserName_Combo", parameters)
                    .ToList();


                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #region GetListPhongBanFromDateCV
        public BaseResponse<List<MODELCombobox>> GetListPhongBanFromDateCV(GetListQuanLyCongViecRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.TaiKhoanDangNhapId);
                if (me != null)
                {
                    userName = me.UserName;
                }
                var parameters = new[]
              {
                     new SqlParameter("@iUserName", userName),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),

            };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_PhongBan_GetListPaging_FromDateCongViec", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion


        #region GetListPhongBan
        public BaseResponse<List<MODELCombobox>> GetListPhongBan(GetListQuanLyCongViecRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.TaiKhoanDangNhapId);
                if (me != null)
                {
                    userName = me.UserName;
                }
                var parameters = new[]
              {
                     new SqlParameter("@iUserName", userName),


            };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_PhongBan_GetList", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox_QuanLy(GetAllPhongBanQuanLyRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();

            string userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

            var parameters = new[]
            {
                new SqlParameter("@iDonViId", request.DonViId),
                new SqlParameter("@iUserId", userId),
            };

            response.Data = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_DM_PHONGBAN_GetAllForCombobox_QuanLy", parameters).ToList();

            return response;
        }
    }
}
