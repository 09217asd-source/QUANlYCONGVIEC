using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using MODELS.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using Newtonsoft.Json;
using System.Reflection;

namespace REPONSITORY.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    [RegisterClassAsTransient]
    public class CHAMCONGService : ICHAMCONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public CHAMCONGService
        (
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

        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetListPaging(GetListChamCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                string ten = _contextAccessor.HttpContext.User.Identity.Name;
                Guid userId = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Ten == ten && !x.IsDeleted).Select(m => m.Id).FirstOrDefault();
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iCaLamViecId", request.CaLamViecId),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongGetListPaging>().ExcuteStoredProcedure("sp_CHAMCONG_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        // GET LIST CHAM CONG TAI KHOAN
        public BaseResponse<GetListPagingResponse> GetListChamCongTaiKhoan(GetListChamCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                string ten = _contextAccessor.HttpContext.User.Identity.Name;
                Guid userId = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.UserName == ten && !x.IsDeleted).Select(m => m.Id).FirstOrDefault();// lấy tài khoản đăng nhập hiện tại
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTaiKhoanHienTaiId", userId),
                    new SqlParameter("@iCaLamViecId", request.CaLamViecId),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongGetListPaging>().ExcuteStoredProcedure("sp_CHAMCONG_THEOTAIKHOAN_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        //QUẢN LÝ CHẤM CÔNG GETLIST
        public BaseResponse<GetListPagingResponse> GetListPaging_QuanLyChamCong(GetListChamCongRequest request)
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

                string userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                var parameters = new[]
                {
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iCaLamViecId", request.CaLamViecId),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongGetListPaging>().ExcuteStoredProcedure("sp_QUANLYCHAMCONG_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<GetListPagingResponse> GetListPaging_QuanLyChamCong_LichSu(GetListChamCongRequest request)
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
                    new SqlParameter("@iLienKetId", request.LienKetId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongGetListPaging>().ExcuteStoredProcedure("sp_QUANLYCHAMCONG_LICHSU_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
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
        public BaseResponse<MODELChamCong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELChamCong>();
            try
            {
                var result = new MODELChamCong();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }
                else
                {
                    result = _mapper.Map<MODELChamCong>(data);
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
        //ham check du lieu
        public static List<string> SoSanhKhacNhau<T>(T oldData, T newData)
        {
            var differences = new List<string>();
            var properties = typeof(T).GetProperties(BindingFlags.Public | BindingFlags.Instance);

            foreach (var prop in properties)
            {
                var oldValue = prop.GetValue(oldData);
                var newValue = prop.GetValue(newData);

                if ((oldValue == null && newValue != null) || (oldValue != null && !oldValue.Equals(newValue)))
                {
                    differences.Add($"{prop.Name}: cũ = {oldValue}, mới = {newValue}");
                }
            }
            return differences;
        }
        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostChamCongRequest> GetByPost(GetByIdRequest request)
        {
            var NguoiDangNhap = _contextAccessor.HttpContext.User.Identity.Name;
            var response = new BaseResponse<PostChamCongRequest>();
            try
            {
                var result = new PostChamCongRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    result.IsEdit = false;
                }
                else
                {
                    var ThongTinNhanVien = GetThongTinById(data.NhanVienId);
                    result = _mapper.Map<PostChamCongRequest>(data);
                    result.MaNV = ThongTinNhanVien.MaNV;
                    result.TenNhanVien = ThongTinNhanVien.HoLot + " " + ThongTinNhanVien.Ten;
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.IsEdit = true;
                    result.NguoiTaoThongTin = NguoiDangNhap == data.NguoiTao;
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
        public TAIKHOAN GetThongTinById(Guid id)
        {
            var thongtin = new TAIKHOAN();
            thongtin = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == id && !x.IsDeleted);
            return thongtin;
        }

        //INSERT
        public BaseResponse<MODELChamCong> Insert(PostChamCongRequest request)
        {
            var response = new BaseResponse<MODELChamCong>();
            try
            {
                var checkData = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => !x.IsDeleted
                && x.NhanVienId == request.NhanVienId
                && x.NgayThang == request.NgayThang
                && x.CaLamViecId == request.CaLamViecId);

                if (checkData != null)
                {
                    throw new Exception("Nhân sự đã được chấm công");
                }

                var add = _mapper.Map<ENTITIES.DBContent.CHAMCONG>(request);

                add.Id = (request.Id != Guid.Empty ? request.Id : Guid.NewGuid());
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                #region XƯ LÝ GIỜ THEO NGÀY THÁNG
                add.GioVao = request.GioVao.HasValue ? request.NgayThang.Date.Add(request.GioVao.Value.TimeOfDay) : null;
                add.GioRa = request.GioRa.HasValue ? request.NgayThang.Date.Add(request.GioRa.Value.TimeOfDay) : null;
                #endregion
                _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Add(add);

                #region Thêm tài liệu đính kèm
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, Path.Combine("CHAMCONG", request.NgayThang.ToString("yyyy-MM-dd")), request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    CHAMCONG_DINHKEM tepDinhKem = new CHAMCONG_DINHKEM();
                    tepDinhKem.Id = attachment.Id;
                    tepDinhKem.Loai = (int)MODELS.COMMON.ChamCong_LoaiDinhKem.Khac;
                    tepDinhKem.ChamCongId = add.Id;
                    tepDinhKem.TenTapTin = attachment.TenFile;
                    tepDinhKem.MoRong = attachment.TenMoRong;
                    tepDinhKem.KichThuoc = attachment.DoLon.Value;
                    tepDinhKem.URL = attachment.Url;
                    _unitOfWork.GetRepository<CHAMCONG_DINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                //Dữ liệu trả về
                var dataReturn = GetById(new GetByIdRequest() { Id = add.Id });
                response.Data = (dataReturn != null ? dataReturn.Data : new MODELChamCong());
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELChamCong> Update(PostChamCongRequest request)
        {
            var response = new BaseResponse<MODELChamCong>();
            try
            {
                var TenDangNhap = _contextAccessor.HttpContext.User.Identity.Name;
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x =>
                x.Id == request.Id);
                if (update != null)
                {
                    #region LƯU LỊCH SỬ
                    //kiem tra co thay doi khong
                    var chekdulieucu = JsonConvert.DeserializeObject<PostChamCong_CheckDuLieuRequest>(JsonConvert.SerializeObject(update));
                    var checkdulieumoi = JsonConvert.DeserializeObject<PostChamCong_CheckDuLieuRequest>(JsonConvert.SerializeObject(request));
                    var khacNhau = SoSanhKhacNhau(chekdulieucu, checkdulieumoi);
                    if (khacNhau.Count > 0)
                    {
                        var ThemDuLieu = _mapper.Map<ENTITIES.DBContent.CHAMCONG_LICHSU>(request);
                        ThemDuLieu.Id = Guid.NewGuid();
                        ThemDuLieu.LienKetId = update.Id;
                        ThemDuLieu.NgayTao = update.NgayTao;
                        ThemDuLieu.NguoiTao = update.NguoiTao;
                        ThemDuLieu.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        ThemDuLieu.NgaySua = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_LICHSU>().Add(ThemDuLieu);
                    }
                    #endregion
                    #region XƯ LÝ GIỜ THEO NGÀY THÁNG
                    if (request.GioVao.HasValue)
                    {
                        update.GioVao = request.NgayThang.Date.Add(request.GioVao.Value.TimeOfDay);
                    }
                    if (request.GioRa.HasValue)
                    {
                        update.GioRa = request.NgayThang.Date.Add(request.GioRa.Value.TimeOfDay);
                    }
                    #endregion
                    var checkData = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id != request.Id && !x.IsDeleted
                    && x.NhanVienId == request.NhanVienId
                    && x.NgayThang == request.NgayThang
                    && x.CaLamViecId == request.CaLamViecId);

                    if (checkData != null)
                    {
                        throw new Exception("Nhân sự đã được chấm công");
                    }

                    var isChamCongTaiHienTruong = update.IsChamCongTaiHienTruong;
                    _mapper.Map(request, update);
                    update.IsChamCongTaiHienTruong = isChamCongTaiHienTruong;
                    update.GioVao = request.GioVao.HasValue ? request.NgayThang.Date.Add(request.GioVao.Value.TimeOfDay) : null;
                    update.GioRa = request.GioRa.HasValue ? request.NgayThang.Date.Add(request.GioRa.Value.TimeOfDay) : null;
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var DinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().GetAll(x => x.ChamCongId == update.Id
                                        && !DinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, Path.Combine("CHAMCONG", request.NgayThang.ToString("yyyy-MM-dd")), request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.CHAMCONG_DINHKEM tepDinhKem = new ENTITIES.DBContent.CHAMCONG_DINHKEM();
                        tepDinhKem.Id = attachment.Id;
                        tepDinhKem.Loai = (int)MODELS.COMMON.ChamCong_LoaiDinhKem.Khac;
                        tepDinhKem.ChamCongId = update.Id;
                        tepDinhKem.TenTapTin = attachment.TenFile;
                        tepDinhKem.MoRong = attachment.TenMoRong;
                        tepDinhKem.KichThuoc = attachment.DoLon.Value;
                        tepDinhKem.URL = attachment.Url;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().Add(tepDinhKem);
                    }
                    #endregion
                    _unitOfWork.Commit();
                    //Dữ liệu trả về
                    var dataReturn = GetById(new GetByIdRequest() { Id = update.Id });
                    response.Data = (dataReturn != null ? dataReturn.Data : new MODELChamCong());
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(",", request.Ids);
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
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().GetAll(x => x.ChamCongId == Id)
                .Select(x => new MODELTepDinhKem
                {
                    Id = x.Id,
                    DoLon = x.KichThuoc,
                    LienKetId = x.ChamCongId,
                    TenFile = x.TenTapTin,
                    TenMoRong = x.MoRong,
                    Url = x.URL,
                    TenTapTinFull = x.TenTapTin + x.MoRong
                }).ToList();

            return result;
        }

        #region CHẤM CÔNG TẠI HIỆN TRƯỜNG
        public BaseResponse<MODELChamCongTaiHienTruong> ChamCongTaiHienTruong_GetById(MODELChamCongGetListPaging request)
        {
            var response = new BaseResponse<MODELChamCongTaiHienTruong>();
            try
            {
                var result = new MODELChamCongTaiHienTruong();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    List<CHAMCONG_DINHKEM> listDinhKem = _unitOfWork.GetRepository<CHAMCONG_DINHKEM>().GetAll(x => x.ChamCongId == data.Id).ToList();
                    result.HoTen = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Id == data.NhanVienId).Select(x => string.Format("{0} {1}", x.HoLot, x.Ten)).FirstOrDefault();
                    result.GioVao = data.GioVao;
                    result.GioRa = data.GioRa;
                    result.NgayThang = data.NgayThang.ToString("dd/MM/yyyy");
                    result.TenCa = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>().GetAll(x => x.Id == data.CaLamViecId).Select(x => x.TenCa).FirstOrDefault();
                    result.HinhChupVao = listDinhKem.Where(x => x.Loai == (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupVao).Select(x => x.URL).FirstOrDefault(string.Empty);
                    result.HinhChupRa = listDinhKem.Where(x => x.Loai == (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupRa).Select(x => x.URL).FirstOrDefault(string.Empty);
                    result.LAT = data.LAT;
                    result.LON = data.LON;
                    result.LAT_RA = data.LAT_RA;
                    result.LON_RA = data.LON_RA;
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
        public bool CheckChamVao(Guid Id)
        {
            var chamcong = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.Id == Id && !x.IsDeleted);
            if (chamcong is not null)
            {
                if (chamcong.GioVao is not null)
                {
                    return true;
                }
            }
            return false;
        }

        public BaseResponse<MODELChamCongTaiHienTruong> ChamCongTaiHienTruong(PostChamCongTaiHienTruongRequest request)
        {

            var response = new BaseResponse<MODELChamCongTaiHienTruong>();
            try
            {
                string ten = _contextAccessor.HttpContext.User.Identity.Name;
                Guid duLieuId = Guid.NewGuid();
                Guid nhanVienId = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.UserName == ten && !x.IsDeleted).Select(m => m.Id).FirstOrDefault();// lấy tài khoản đăng nhập hiện tại                                                                                                                                                        //DateTime ngayChamCong = DateTime.Now;
                DateTime ngayChamCong = DateTime.Now;
                TimeOnly gioChamCong = TimeOnly.FromDateTime(ngayChamCong);                                                                                                                                                      //TimeOnly gioChamCong = TimeOnly.FromDateTime(ngayChamCong);
                bool IsCheckIn = true;                                                                                                                                                                                                 //Guid caLamViecId = Guid.Empty;
                #region LẤY CA LÀM VIỆC
                // 10/12 Đợt 8: ca theo người (lịch ca gán theo tuần / đổi ca đã duyệt — dbo.fn_CC_CaNguoi); không gán hoặc lỗi → Ca hành chính như trước
                Guid caLamViecId = Guid.Parse("B8773D4F-CB6D-4D55-8BDA-7E628705AE26");
                try
                {
                    var caGan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CALAMVIEC>().ExcuteSQLFirstOrDefault(
                        "SELECT c.* FROM dbo.DM_CALAMVIEC c WHERE c.Id = (SELECT TOP 1 CaId FROM dbo.fn_CC_CaNguoi('" + nhanVienId.ToString("D") + "', CAST(GETDATE() AS DATE)))");
                    if (caGan != null && caGan.Id != Guid.Empty) caLamViecId = caGan.Id;
                }
                catch { }
                #endregion
                #region CHẤM CÔNG THEO QUY TẮC CHẤM VÀO 1 AND ALL CHẤM RA
                var DuLieuChamCong = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Find(x => x.NhanVienId == nhanVienId && x.NgayThang.Date == ngayChamCong.Date && !x.IsDeleted);
                if (DuLieuChamCong == null)
                {
                    _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Add(new ENTITIES.DBContent.CHAMCONG()
                    {
                        Id = duLieuId,
                        NhanVienId = nhanVienId,
                        NgayThang = ngayChamCong,
                        GioVao = ngayChamCong,
                        CaLamViecId = caLamViecId,   // 10/12 Đợt 8: ca theo người (mặc định Ca hành chính)
                        LAT = request.LAT.HasValue ? Math.Round(request.LAT.Value, 8) : null,
                        LON = request.LON.HasValue ? Math.Round(request.LON.Value, 8) : null,
                        NgayTao = DateTime.Now,
                        NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                        NgaySua = DateTime.Now,
                        NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                        IsDeleted = false,
                        IsChamCongTaiHienTruong = true
                    });
                }
                else
                {
                    DuLieuChamCong.GioRa = ngayChamCong;
                    if (request.LAT.HasValue) DuLieuChamCong.LAT_RA = Math.Round(request.LAT.Value, 8);
                    if (request.LON.HasValue) DuLieuChamCong.LON_RA = Math.Round(request.LON.Value, 8);
                    DuLieuChamCong.IsChamCongTaiHienTruong = true;
                    DuLieuChamCong.NgaySua = DateTime.Now;
                    DuLieuChamCong.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().Update(DuLieuChamCong);
                    duLieuId = DuLieuChamCong.Id;
                    IsCheckIn = false;
                }
                #region ĐÍNH KÈM (HÌNH CHỤP)
                var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().GetAll(x => x.ChamCongId == duLieuId
                                    && x.Loai == (IsCheckIn ? (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupVao : (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupRa)).ToList();
                foreach (var attachment in ListDinhKemCanXoa)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                    if (System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG_DINHKEM>().DeleteRange(ListDinhKemCanXoa);
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(duLieuId, _webHostEnvironment.WebRootPath, Path.Combine("CHAMCONG", ngayChamCong.ToString("yyyy-MM-dd")), request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    CHAMCONG_DINHKEM tepDinhKem = new CHAMCONG_DINHKEM();
                    tepDinhKem.Id = attachment.Id;
                    tepDinhKem.Loai = IsCheckIn ? (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupVao : (int)MODELS.COMMON.ChamCong_LoaiDinhKem.HinhChupRa;
                    tepDinhKem.ChamCongId = duLieuId;
                    tepDinhKem.TenTapTin = CheckChamVao(duLieuId) == true ? "HinhChupChamRa" : "HinhChupChamVao";
                    tepDinhKem.MoRong = attachment.TenMoRong;
                    tepDinhKem.KichThuoc = attachment.DoLon.Value;
                    tepDinhKem.URL = attachment.Url;
                    _unitOfWork.GetRepository<CHAMCONG_DINHKEM>().Add(tepDinhKem);
                }
                #endregion

                _unitOfWork.Commit();

                //Dữ liệu trả về
                var dataReturn = ChamCongTaiHienTruong_GetById(new MODELChamCongGetListPaging() { Id = duLieuId });
                response.Data = dataReturn != null ? dataReturn.Data : new MODELChamCongTaiHienTruong();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion
        #region THỐNG KÊ KẾT QUẢ CHẤM CÔNG CÁ NHÂN THEO THÁNG
        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> ThongKeKetQuaChamCongCaNhanTheoThang(GetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                string ten = _contextAccessor.HttpContext.User.Identity.Name;
                Guid TaiKhoanHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Ten == ten && !x.IsDeleted).Select(m => m.Id).FirstOrDefault();// lấy tài khoản đăng nhập hiện tại
                int ThangHienTai = int.Parse(DateTime.Now.ToString("MM"));
                int NamHienTai = int.Parse(DateTime.Now.ToString("yyyy"));
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iNam", NamHienTai),
                    new SqlParameter("@iThang", ThangHienTai),
                    new SqlParameter("@iTaiKhoanHienTaiId", TaiKhoanHienTai),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongCaNhan_ThangGetListPaging>().ExcuteStoredProcedure("sp_ChamCong_KetQuaChamCong_canhan_theothang_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion
    }
}
#endregion