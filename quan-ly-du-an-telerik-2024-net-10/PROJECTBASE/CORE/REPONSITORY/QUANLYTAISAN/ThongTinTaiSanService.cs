using Aspose.BarCode.Generation;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Dtos;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.QUANLYTAISAN
{
    [RegisterClassAsTransient]
    public class ThongTinTaiSanService : IThongTinTaiSanService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public ThongTinTaiSanService(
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
        // lấy danh sách
        public BaseResponse<GetListPagingResponse> GetList(PostThongTinTaiSanGetListPagingRequest request)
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
                    new SqlParameter("@iTrangThaiId", request.TrangThaiId.HasValue ? request.TrangThaiId : DBNull.Value),
                    new SqlParameter("@iDonViQuanLyId", request.DonViQuanLyId.HasValue ? request.DonViQuanLyId : DBNull.Value),
                    new SqlParameter("@iPhongBanQuanLyId", request.PhongBanQuanLyId.HasValue ? request.PhongBanQuanLyId : DBNull.Value),
                    new SqlParameter("@iChungLoaiTaiSanId", request.ChungLoaiTaiSanId.HasValue ? request.ChungLoaiTaiSanId : DBNull.Value),
                    new SqlParameter("@iLoaiTaiSanId", request.LoaiTaiSanId.HasValue ? request.LoaiTaiSanId : DBNull.Value),
                    new SqlParameter("@iNguoiQuanLyId", request.NguoiQuanLyId.HasValue ? request.NguoiQuanLyId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELGetListThongTinTaiSan>().ExcuteStoredProcedure("sp_THONGTINTAISAN_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELThongTinTaiSan> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELThongTinTaiSan>();
            try
            {
                var result = new MODELThongTinTaiSan();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELThongTinTaiSan>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.ListLichSuSuDung = GetListLichSuSuDungTaiSan(result.Id);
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
        // thêm sửa thông tin
        public BaseResponse<PostThongTinTaiSanRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostThongTinTaiSanRequest>();
            try
            {
                var result = new PostThongTinTaiSanRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.MaTaiSan = DateTime.Now.ToString("ddMMyyyHHmmss");
                    result.DonViQuanLyId = _unitOfWork.GetRepository<DM_DONVI>().GetAll(x => !x.IsDeleted && x.IsDefault).FirstOrDefault()?.Id??Guid.Empty;
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostThongTinTaiSanRequest>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.ListLichSuSuDung = GetListLichSuSuDungTaiSan(result.Id);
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
        public BaseResponse<MODELThongTinTaiSan> Insert(PostThongTinTaiSanRequest request)
        {
            var response = new BaseResponse<MODELThongTinTaiSan>();
            try
            {
                var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(p => !p.IsDeleted && (p.MaTaiSan.ToLower() == request.MaTaiSan.ToLower()));
                if (checkIn is not null)
                {
                    throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!");
                }
                var add = _mapper.Map<ENTITIES.DBContent.THONGTINTAISAN>(request);
                // Cấp Id NGAY (DB chỉ sinh Id khi lưu) — trước đây Id còn rỗng nên mã vạch, tệp đính kèm, chuyển giao,
                // lịch sử sử dụng đều gắn vào Guid rỗng 0000… (PROD: 199 chuyển giao + 30 lịch sử mồ côi)
                if (add.Id == Guid.Empty) add.Id = Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.IsXacNhan = false;
                add.BarCode = GenerateBarCode(add.Id);
                _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Add(add);

                #region TỆP ĐÍNH KÈM
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "TAISAN", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    THONGTINTAISAN_TEPDINHKEM tepDinhKem = new THONGTINTAISAN_TEPDINHKEM();
                    tepDinhKem.Id = attachment.Id;
                    tepDinhKem.LienKetId = add.Id;
                    tepDinhKem.TenFile = attachment.TenFile;
                    tepDinhKem.TenMoRong = attachment.TenMoRong;
                    tepDinhKem.DoLon = attachment.DoLon.Value;
                    tepDinhKem.Url = attachment.Url;
                    _unitOfWork.GetRepository<THONGTINTAISAN_TEPDINHKEM>().Add(tepDinhKem);
                }
                #endregion

                // CHUYỂN GIAO TÀI SẢN
                if (request.NguoiQuanLyId.HasValue)
                {
                    var chuyengiao = new THONGTINTAISAN_CHUYENGIAO
                    {
                        Id = Guid.NewGuid(),
                        TaiSanId = add.Id,
                        NguoiQuanLyId = request.NguoiQuanLyId.Value,
                        NgayGiao = request.NgayDuocGiao.GetValueOrDefault(DateTime.Now),
                        IsXacNhan = false,
                        GhiChu = request.GhiChu,
                        NgayTao = DateTime.Now,
                        NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                        NgaySua = DateTime.Now,
                        NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                        IsActived = true,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO>().Add(chuyengiao);
                }

                #region LỊCH SỬ SỬ DỤNG
                if (request.ListLichSuSuDung.Count > 0)
                {
                    var checkLichSu = request.ListLichSuSuDung.GroupBy(x => new { x.DuAnId, x.NoiLamViecId }).Select(g => new
                    {
                        Key = g.Key,
                        SoLuongTrung = g.Count()
                    }).ToList();

                    if (checkLichSu.Where(x => x.SoLuongTrung > 1).FirstOrDefault() != null)
                    {
                        throw new Exception("Danh sách chi phí thực hiện trùng nội dung");
                    }


                    foreach (var item in request.ListLichSuSuDung)
                    {
                        var chiTiet = new ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG();
                        _mapper.Map(item, chiTiet);

                        chiTiet.Id = item.Id != Guid.Empty ? item.Id : Guid.NewGuid();
                        chiTiet.TaiSanId = add.Id;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG>().Add(chiTiet);
                    }
                }
                #endregion


                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELThongTinTaiSan>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //UPDATE
        public BaseResponse<MODELThongTinTaiSan> Update(PostThongTinTaiSanRequest request)
        {
            var response = new BaseResponse<MODELThongTinTaiSan>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    // CHUYỂN GIAO TÀI SẢN
                    if (request.NguoiQuanLyId.GetValueOrDefault() != Guid.Empty)
                    {
                        if (request.NguoiQuanLyId != update.NguoiQuanLyId || request.NgayDuocGiao != update.NgayDuocGiao)
                        {
                            var chuyengiao = new THONGTINTAISAN_CHUYENGIAO
                            {
                                Id = Guid.NewGuid(),
                                TaiSanId = update.Id,
                                NguoiQuanLyId = request.NguoiQuanLyId.Value,
                                NgayGiao = request.NgayDuocGiao.GetValueOrDefault(DateTime.Now),
                                IsXacNhan = false,
                                GhiChu = request.GhiChu,
                                NgayTao = DateTime.Now,
                                NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                                NgaySua = DateTime.Now,
                                NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                                IsActived = true,
                                IsDeleted = false
                            };
                            _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO>().Add(chuyengiao);
                        }
                    }
                    else
                    {
                        request.NguoiQuanLyId = update.NguoiQuanLyId;
                    }

                    //var NguoiQuanLyId = update.NguoiQuanLyId;
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    update.BarCode = GenerateBarCode(update.Id);
                    //update.NguoiQuanLyId = NguoiQuanLyId; // KHÔNG CHO PHÉP CẬP NHẬT NGƯỜI QUẢN LÝ Ở ĐÂY
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(update);

                    #region Update danh sách tài liệu đính kèm
                    var DinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
                                        && !DinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "TAISAN", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        THONGTINTAISAN_TEPDINHKEM tepDinhKem = new THONGTINTAISAN_TEPDINHKEM();
                        tepDinhKem.Id = attachment.Id;
                        tepDinhKem.LienKetId = update.Id;
                        tepDinhKem.TenFile = attachment.TenFile;
                        tepDinhKem.TenMoRong = attachment.TenMoRong;
                        tepDinhKem.DoLon = attachment.DoLon.Value;
                        tepDinhKem.Url = attachment.Url;
                        _unitOfWork.GetRepository<THONGTINTAISAN_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    #region LỊCH SỬ SỬ DỤNG
                    if (request.ListLichSuSuDung.Count > 0)
                    {
                        var checkDuAnTrong = request.ListLichSuSuDung.Where(x => !x.DuAnId.HasValue).ToList();
                        if (checkDuAnTrong.Count > 0)
                        {
                            throw new Exception("Lịch sử sử dụng - dự án không được trống");
                        }

                        var checkLichSu = request.ListLichSuSuDung.GroupBy(x => new { x.DuAnId, x.NoiLamViecId }).Select(g => new
                        {
                            Key = g.Key,
                            SoLuongTrung = g.Count()
                        }).ToList();

                        if (checkLichSu.Where(x => x.SoLuongTrung > 1).FirstOrDefault() != null)
                        {
                            throw new Exception("Danh sách chi phí thực hiện trùng nội dung");
                        }
                    }

                    var listLichSuSuDungHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG>().GetAll(x => x.TaiSanId == update.Id).ToList();
                    var listLichSuSuDungCanXoa = listLichSuSuDungHienTai.Where(x => !request.ListLichSuSuDung.Any(y => y.Id == x.Id)).ToList();

                    if (listLichSuSuDungCanXoa.Count > 0)
                    {
                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG>().DeleteRange(listLichSuSuDungCanXoa);
                    }
                    foreach (var item in request.ListLichSuSuDung)
                    {
                        var chiTiet = listLichSuSuDungHienTai.Find(x => x.Id == item.Id);
                        if (chiTiet != null)
                        {
                            _mapper.Map(item, chiTiet);
                            chiTiet.TaiSanId = update.Id;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG>().Update(chiTiet);
                        }
                        else
                        {
                            chiTiet = new ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG();
                            _mapper.Map(item, chiTiet);

                            chiTiet.Id = item.Id != Guid.Empty ? item.Id : Guid.NewGuid();
                            chiTiet.TaiSanId = update.Id;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_LICHSUSUDUNG>().Add(chiTiet);
                        }
                    }
                    #endregion

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELThongTinTaiSan>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(delete);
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

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenTaiSan,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }

        #region TÀI SẢN ĐANG QUẢN LÝ
        public BaseResponse<string> XacNhanTaiSan(POSTXacNhanThongTinTaiSanRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var nhansu = NhanSuCuaToi();   // [11/12] theo TAIKHOAN.NhanSuId (mã nhân sự đổi theo quy cách, không còn = tên đăng nhập)
                if (nhansu == null)
                {
                    throw new Exception("Nhân sự không có quyền xác nhận tài sản");
                }

                foreach (var id in request.Ids)
                {
                    var xacnhan = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == id);
                    if (xacnhan != null)
                    {
                        // THÔNG TIN TÀI SẢN
                        xacnhan.IsXacNhan = true;
                        xacnhan.NguoiSua = username;
                        xacnhan.NgaySua = DateTime.Now;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(xacnhan);

                        // LỊCH SỬ CHUYỂN GIAO TÀI SẢN
                        // NẾU CÓ LỊCH SỬ CHUYỂN GIAO THÌ MỚI CẬP NHẬT XÁC NHẬN
                        var lichsu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO>()
                            .GetAll(x => x.TaiSanId == id
                            && x.NguoiQuanLyId == nhansu.Id
                            && !x.IsDeleted)
                            .OrderByDescending(x => x.NgayTao)
                            .FirstOrDefault();

                        if (lichsu != null)
                        {
                            lichsu.IsXacNhan = true;
                            lichsu.NguoiSua = username;
                            lichsu.NgaySua = DateTime.Now;
                            _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO>().Update(lichsu);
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

        public BaseResponse<GetListPagingResponse> GetListTaiSanDangQuanLy(PostThongTinTaiSanGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iChungLoaiTaiSanId", request.ChungLoaiTaiSanId.HasValue ? request.ChungLoaiTaiSanId : DBNull.Value),
                    new SqlParameter("@iLoaiTaiSanId", request.LoaiTaiSanId.HasValue ? request.LoaiTaiSanId : DBNull.Value),
                    new SqlParameter("@iXacNhanId", request.XacNhanId.HasValue ? request.XacNhanId : DBNull.Value),
                    new SqlParameter("@iNguoiQuanLyId", userId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongTinTaiSan>()
                    .ExcuteStoredProcedure("sp_TAISANDANGQUANLY_GetListPaging", parameters)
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

        public BaseResponse<List<MODELCombobox>> GetAllTaiSanDangQuanLyForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var nhansu = NhanSuCuaToi();   // [11/12] theo TAIKHOAN.NhanSuId
                if (nhansu == null)
                {
                    throw new Exception("Nhân sự không có quyền xác nhận tài sản");
                }

                var data = _unitOfWork.GetRepository<THONGTINTAISAN>()
                    .GetAll(x => x.NguoiQuanLyId == nhansu.Id && !x.IsDeleted)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = x.MaTaiSan + " - " + x.TenTaiSan,
                    Value = x.Id.ToString(),
                }).OrderBy(x => x.Text).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion

        #region GIÁ TRỊ, KHẤU HAO, VÒNG ĐỜI
        public BaseResponse<List<MODELGiaTriTaiSan>> GiaTri()
        {
            var response = new BaseResponse<List<MODELGiaTriTaiSan>>();
            try
            {
                response.Data = TinhGiaTri(_unitOfWork, DateTime.Today);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Số tháng tròn từ ngày đưa vào dùng đến hôm nay
        private static int SoThangTron(DateTime tu, DateTime den) =>
            Math.Max(0, (den.Year - tu.Year) * 12 + den.Month - tu.Month - (den.Day < tu.Day && den.Day < DateTime.DaysInMonth(den.Year, den.Month) ? 1 : 0));

        // Dùng chung cho tab Giá trị, tab Cần chú ý và cảnh báo trên header
        public static List<MODELGiaTriTaiSan> TinhGiaTri(IUnitOfWork unitOfWork, DateTime homNay, Guid? chiTaiSan = null)
        {
            const int hanXacNhan = 3;
            var trangThai = unitOfWork.GetRepository<SYS_TRANGTHAITAISAN>().GetAll().ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var loai = unitOfWork.GetRepository<DM_LOAITAISAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var taiSan = unitOfWork.GetRepository<THONGTINTAISAN>().GetAll(x => !x.IsDeleted && (chiTaiSan == null || x.Id == chiTaiSan))
                .Select(x => new { x.Id, x.MaTaiSan, x.TenTaiSan, x.LoaiTaiSanId, x.NguoiQuanLyId, x.NgayDuocGiao, x.NgaySuDung, x.NgayMua, x.NguyenGia, x.TyLeKhauHao, x.TyLeHaoMon, x.TrangThaiId, x.IsXacNhan }).ToList();
            var nguoiIds = taiSan.Where(x => x.NguoiQuanLyId.HasValue).Select(x => x.NguoiQuanLyId!.Value).Distinct().ToList();
            var nguoi = unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => nguoiIds.Contains(x.Id))
                .Select(x => new { x.Id, x.HoTen, DangLam = x.IsActived && !x.IsDeleted }).ToList().ToDictionary(x => x.Id);
            var coViTri = TaiSanCoViTri(unitOfWork);
            var xuLy = unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().GetAll(x => !x.IsDeleted && (chiTaiSan == null || x.TaiSanId == chiTaiSan))
                .Select(x => new { x.TaiSanId, x.TinhTrangId }).ToList().ToLookup(x => x.TaiSanId);

            return taiSan.Select(x =>
                {
                    var coNguoi = x.NguoiQuanLyId.HasValue && x.NguoiQuanLyId != Guid.Empty;
                    var giu = coNguoi ? nguoi.GetValueOrDefault(x.NguoiQuanLyId!.Value) : null;
                    var ten = trangThai.GetValueOrDefault(x.TrangThaiId);
                    var m = new MODELGiaTriTaiSan
                    {
                        Id = x.Id, MaTaiSan = x.MaTaiSan, TenTaiSan = x.TenTaiSan, TrangThai = ten,
                        LoaiTaiSan = x.LoaiTaiSanId.HasValue ? loai.GetValueOrDefault(x.LoaiTaiSanId.Value) : null,
                        NguoiQuanLy = giu?.HoTen,
                        // Đã thanh lý, mất, huỷ: không còn tính vào giá trị đang dùng
                        NgungDung = System.Text.RegularExpressions.Regex.IsMatch(ten ?? "", @"^(đã )?(thanh lý|thanh lí|mất|huỷ|hủy|tiêu hủy|tiêu huỷ)", System.Text.RegularExpressions.RegexOptions.IgnoreCase),
                        NguyenGia = (decimal)(x.NguyenGia ?? 0),
                        TyLe = x.TyLeKhauHao > 0 ? x.TyLeKhauHao.Value : x.TyLeHaoMon ?? 0,
                        NgayTinh = x.NgaySuDung ?? x.NgayMua ?? x.NgayDuocGiao,
                        SoLanXuLy = xuLy[x.Id].Count()
                    };
                    if (m.NgayTinh.HasValue) m.SoThang = SoThangTron(m.NgayTinh.Value.Date, homNay);
                    if (m.NgungDung) return m;

                    if (coNguoi && giu?.DangLam != true) m.ChuY.Add("NGUOINGHI");
                    if (!coNguoi) m.ChuY.Add("CHUAGIAO");
                    if (coNguoi && x.IsXacNhan != true && x.NgayDuocGiao.HasValue)
                    {
                        m.SoNgayCho = (homNay - x.NgayDuocGiao.Value.Date).Days;
                        if (m.SoNgayCho >= hanXacNhan) m.ChuY.Add("CHUAXACNHAN");
                    }
                    if (xuLy[x.Id].Any(v => v.TinhTrangId != 3)) m.ChuY.Add("CHOXULY");
                    if (m.HetKhauHao) m.ChuY.Add("HETKHAUHAO");
                    if (m.NguyenGia <= 0 || m.TyLe <= 0 || !m.NgayTinh.HasValue) m.ChuY.Add("THIEUGIATRI");
                    if (!coViTri.Contains(x.Id)) m.ChuY.Add("CHUAVITRI");
                    return m;
                })
                .OrderByDescending(x => x.NguyenGia).ThenBy(x => x.TenTaiSan).ToList();
        }

        // Dòng thời gian của một tài sản: mua, đưa vào dùng, chuyển giao, phân cho dự án, sửa chữa, hết khấu hao
        public BaseResponse<MODELHoSoVongDoi> VongDoi(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELHoSoVongDoi>();
            try
            {
                var id = request.Id ?? Guid.Empty;
                var ts = _unitOfWork.GetRepository<THONGTINTAISAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy tài sản.");
                var kq = new MODELHoSoVongDoi { GiaTri = TinhGiaTri(_unitOfWork, DateTime.Today, id).FirstOrDefault() };
                void Them(DateTime? ngay, string loai, string tieuDe, string? moTa = null)
                {
                    if (ngay.HasValue) kq.DongThoiGian.Add(new MODELVongDoiTaiSan { Ngay = ngay.Value, Loai = loai, TieuDe = tieuDe, MoTa = string.IsNullOrWhiteSpace(moTa) ? null : moTa.Trim() });
                }

                Them(ts.NgayMua, "MUA", "Mua tài sản", ts.NguyenGia > 0 ? $"Nguyên giá {ts.NguyenGia.Value.ToString("N0", new System.Globalization.CultureInfo("vi-VN"))} đ" : null);
                Them(ts.NgaySuDung, "SUDUNG", "Đưa vào sử dụng");

                var chuyen = _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO>().GetAll(x => x.TaiSanId == id && !x.IsDeleted)
                    .Select(x => new { x.NguoiQuanLyId, x.NgayGiao, x.IsXacNhan, x.GhiChu }).ToList();
                var nguoiIds = chuyen.Select(x => x.NguoiQuanLyId).Distinct().ToList();
                var nguoi = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => nguoiIds.Contains(x.Id)).Select(x => new { x.Id, x.HoTen }).ToList().ToDictionary(x => x.Id, x => x.HoTen);
                foreach (var x in chuyen)
                    Them(x.NgayGiao, "GIAO", $"Giao cho {nguoi.GetValueOrDefault(x.NguoiQuanLyId) ?? "người quản lý"}", (x.IsXacNhan ? "Đã xác nhận nhận" : "Chưa xác nhận nhận") + (string.IsNullOrWhiteSpace(x.GhiChu) ? "" : " · " + x.GhiChu));

                var dung = _unitOfWork.GetRepository<THONGTINTAISAN_LICHSUSUDUNG>().GetAll(x => x.TaiSanId == id).Select(x => new { x.DuAnId, x.NgayApDung }).ToList();
                var duAnIds = dung.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnIds.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
                foreach (var x in dung.Where(x => x.DuAnId.HasValue))
                    Them(x.NgayApDung, "DUAN", "Phục vụ dự án", duAn.GetValueOrDefault(x.DuAnId!.Value));

                var loaiXuLy = _unitOfWork.GetRepository<DM_LOAIXULY>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                foreach (var x in _unitOfWork.GetRepository<TAISAN_TAISANCANXULY>().GetAll(x => x.TaiSanId == id && !x.IsDeleted).ToList())
                    Them(x.NgayXuLy ?? x.NgayTao, "XULY", loaiXuLy.GetValueOrDefault(x.LoaiXuLyId) ?? "Xử lý tài sản",
                        string.Join(" · ", new[] { x.TinhTrangId == 3 ? "Đã xử lý" : x.TinhTrangId == 2 ? "Đang xử lý" : "Chờ xử lý", x.LyDo, x.DeXuat }.Where(v => !string.IsNullOrWhiteSpace(v))));

                Them(kq.GiaTri?.NguyenGia > 0 ? kq.GiaTri.NgayHet : null, "HETKH", kq.GiaTri?.HetKhauHao == true ? "Đã khấu hao hết" : "Dự kiến khấu hao hết");
                kq.DongThoiGian = kq.DongThoiGian.OrderByDescending(x => x.Ngay).ToList();
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion

        #region VỊ TRÍ TÀI SẢN
        /* 17/12/2026: vị trí tài sản lưu ở sổ toạ độ chung HT_VITRI_MACDINH Loai TAISAN (RefId = tài sản; cho phép chỉ có địa chỉ), mỗi lần cập nhật
           ghi một dòng HT_VITRI_MACDINH_LS nên giữ được lịch sử — qua REPONSITORY.HETHONG.ViTriDiemSo / dbo.sp_VITRI_Diem.
           (Trước 17/12: DUAN_THONGBAO_NHACVIEC LoaiNhac TOADOTS, NoiDung JSON { Lat, Lon, DiaChi, GhiChu } — đã chuyển bằng gom_toado_htvitri_17-12.sql.)
           Nhắc người giữ cập nhật là lời nhắc NHAC bình thường (hiện ở chuông, nhắc lại mỗi ngày), Khoa "VITRITS|<id>", tự đóng khi đã có vị trí. */
        public const string TOADOTS = "TOADOTS";
        private const string KHOA_NHAC_VITRI = "VITRITS|";
        private const string URL_NHAC_VITRI = "/TaiSanDangQuanLy/Index#vi-tri";

        private sealed class ToaDoTaiSan
        {
            public decimal? Lat { get; set; }
            public decimal? Lon { get; set; }
            public string? DiaChi { get; set; }
            public string? GhiChu { get; set; }
        }

        private static ToaDoTaiSan DocToaDo(string? t)
        {
            if (t != null && t.TrimStart().StartsWith('{')) try { return JsonConvert.DeserializeObject<ToaDoTaiSan>(t) ?? new ToaDoTaiSan(); } catch (JsonException) { }
            return new ToaDoTaiSan();
        }

        private static bool CoToaDo(ToaDoTaiSan v) => v.Lat.HasValue && v.Lon.HasValue || !string.IsNullOrWhiteSpace(v.DiaChi);

        // Tài sản đã từng có vị trí (bản mới nhất còn tọa độ hoặc địa chỉ); dùng cho cảnh báo CHUAVITRI
        public static HashSet<Guid> TaiSanCoViTri(IUnitOfWork unitOfWork) =>
            REPONSITORY.HETHONG.ViTriDiemSo.DanhSach(unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.TAISAN)
                .Where(x => x.RefId != null && CoToaDo(new ToaDoTaiSan { Lat = x.Lat, Lon = x.Lon, DiaChi = x.DiaChi })).Select(x => x.RefId!.Value).ToHashSet();

        private THONGTINNHANSU? NhanSuCuaToi()
        {
            var username = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrEmpty(username)) return null;
            // [11/12/2026] tài khoản ↔ hồ sơ: ưu tiên TAIKHOAN.NhanSuId, thiếu mới dùng MaNV / UserName = MaNhanSu (CLAUDE.md mục 3)
            var tk = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.UserName == username && !x.IsDeleted).Select(x => new { x.NhanSuId, x.MaNV }).FirstOrDefault();
            if (tk?.NhanSuId != null) { var ns = _unitOfWork.GetRepository<THONGTINNHANSU>().Find(x => x.Id == tk.NhanSuId.Value && !x.IsDeleted); if (ns != null) return ns; }
            var maNv = tk?.MaNV;
            return _unitOfWork.GetRepository<THONGTINNHANSU>().Find(x => !x.IsDeleted && ((maNv != null && x.MaNhanSu == maNv) || x.MaNhanSu == username));
        }

        /// <summary>Mọi tài sản (chiCuaToi: chỉ tài sản người đăng nhập đang giữ) kèm vị trí hiện tại và lời nhắc đang mở</summary>
        public BaseResponse<List<MODELViTriTaiSan>> ViTri(bool chiCuaToi)
        {
            var response = new BaseResponse<List<MODELViTriTaiSan>>();
            try
            {
                var toi = NhanSuCuaToi();
                if (chiCuaToi && toi == null) { response.Data = new(); return response; }
                var giaTri = TinhGiaTri(_unitOfWork, DateTime.Today).ToDictionary(x => x.Id);
                var taiSan = _unitOfWork.GetRepository<THONGTINTAISAN>().GetAll(x => !x.IsDeleted && (!chiCuaToi || x.NguoiQuanLyId == toi!.Id))
                    .Select(x => new { x.Id, x.MaTaiSan, x.TenTaiSan, x.SoLuong, x.LoaiTaiSanId, x.ChungLoaiTaiSanId, x.PhongBanQuanLyId, x.NguoiQuanLyId }).ToList();
                var ids = taiSan.Select(x => x.Id).ToList();
                var loai = _unitOfWork.GetRepository<DM_LOAITAISAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var chung = _unitOfWork.GetRepository<DM_CHUNGLOAITAISAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var nguoiIds = taiSan.Where(x => x.NguoiQuanLyId.HasValue).Select(x => x.NguoiQuanLyId!.Value).Distinct().ToList();
                var nguoi = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => nguoiIds.Contains(x.Id)).Select(x => new { x.Id, x.HoTen, x.PhongBanId, DangLam = x.IsActived && !x.IsDeleted }).ToList().ToDictionary(x => x.Id);
                var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                var idSet = ids.ToHashSet();
                var viTri = REPONSITORY.HETHONG.ViTriDiemSo.DanhSach(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.TAISAN)
                    .Where(x => x.RefId is Guid g && idSet.Contains(g)).GroupBy(x => x.RefId!.Value).ToDictionary(g => g.Key, g => g.First());
                var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.UserName, x.HoLot, x.Ten }).ToList()
                    .GroupBy(x => x.UserName, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => (g.First().HoLot + " " + g.First().Ten).Trim(), StringComparer.OrdinalIgnoreCase);
                var nhac = repo.GetAll(x => x.LoaiNhac == "NHAC" && !x.DaAn && x.Url == URL_NHAC_VITRI).ToList()
                    .Select(x => new { x.NgayTao, Khoa = JsonConvert.DeserializeObject<Dictionary<string, object>>(x.NoiDung ?? "{}")?.GetValueOrDefault("Khoa")?.ToString() })
                    .Where(x => x.Khoa != null && x.Khoa.StartsWith(KHOA_NHAC_VITRI)).GroupBy(x => x.Khoa!).ToDictionary(g => g.Key, g => g.Max(x => x.NgayTao));

                response.Data = taiSan.Select(x =>
                {
                    var g = giaTri.GetValueOrDefault(x.Id); var n = x.NguoiQuanLyId.HasValue ? nguoi.GetValueOrDefault(x.NguoiQuanLyId.Value) : null;
                    var m = new MODELViTriTaiSan
                    {
                        Id = x.Id, MaTaiSan = x.MaTaiSan, TenTaiSan = x.TenTaiSan, SoLuong = x.SoLuong ?? 0,
                        LoaiTaiSan = x.LoaiTaiSanId.HasValue ? loai.GetValueOrDefault(x.LoaiTaiSanId.Value) : null,
                        ChungLoai = x.ChungLoaiTaiSanId.HasValue ? chung.GetValueOrDefault(x.ChungLoaiTaiSanId.Value) : null,
                        PhongBan = x.PhongBanQuanLyId.HasValue ? phong.GetValueOrDefault(x.PhongBanQuanLyId.Value) : n?.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null,
                        NguoiQuanLyId = x.NguoiQuanLyId, NguoiQuanLy = n?.HoTen, NguoiNghi = n != null && !n.DangLam,
                        TrangThai = g?.TrangThai, NgungDung = g?.NgungDung ?? false, NguyenGia = g?.NguyenGia ?? 0,
                        CuaToi = toi != null && x.NguoiQuanLyId == toi.Id
                    };
                    if (viTri.TryGetValue(x.Id, out var v))
                    {
                        if (CoToaDo(new ToaDoTaiSan { Lat = v.Lat, Lon = v.Lon, DiaChi = v.DiaChi }) && v.NgaySua is DateTime ngay)
                        {
                            m.Lat = v.Lat; m.Lon = v.Lon; m.DiaChi = v.DiaChi; m.GhiChuViTri = v.GhiChu; m.NgayCapNhat = ngay;
                            m.NguoiCapNhat = v.NguoiSua == null ? null : tk.GetValueOrDefault(v.NguoiSua) ?? v.NguoiSua; m.SoNgayCapNhat = (DateTime.Today - ngay.Date).Days;
                        }
                    }
                    if (nhac.TryGetValue(KHOA_NHAC_VITRI + x.Id, out var nn)) { m.DangNhac = true; m.NgayNhac = nn; }
                    return m;
                }).OrderBy(x => x.CoViTri).ThenBy(x => x.TenTaiSan).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELLichSuViTriTaiSan>> LichSuViTri(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELLichSuViTriTaiSan>>();
            try
            {
                var id = request.Id ?? Guid.Empty;
                var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.UserName, x.HoLot, x.Ten }).ToList()
                    .GroupBy(x => x.UserName, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => (g.First().HoLot + " " + g.First().Ten).Trim(), StringComparer.OrdinalIgnoreCase);
                response.Data = REPONSITORY.HETHONG.ViTriDiemSo.LichSu(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.TAISAN, id, 50)
                    .Select(x => new MODELLichSuViTriTaiSan { Ngay = x.NgaySua ?? DateTime.MinValue, Lat = x.Lat, Lon = x.Lon, DiaChi = x.DiaChi, GhiChu = x.GhiChu, NguoiCapNhat = x.NguoiSua == null ? null : tk.GetValueOrDefault(x.NguoiSua) ?? x.NguoiSua }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Cập nhật vị trí; chiCuaToi: chỉ người đang giữ tài sản mới được cập nhật. Có vị trí thì tự đóng lời nhắc đang mở</summary>
        public BaseResponse<string> LuuViTri(LuuViTriTaiSanRequest request, bool chiCuaToi)
        {
            var response = new BaseResponse<string>();
            try
            {
                var username = _contextAccessor.HttpContext?.User?.Identity?.Name ?? throw new Exception("Chưa đăng nhập.");
                var ts = _unitOfWork.GetRepository<THONGTINTAISAN>().Find(x => x.Id == request.Id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy tài sản.");
                if (chiCuaToi) { var toi = NhanSuCuaToi(); if (toi == null || ts.NguoiQuanLyId != toi.Id) throw new Exception("Bạn chỉ cập nhật được vị trí tài sản mình đang giữ."); }
                var diaChi = string.IsNullOrWhiteSpace(request.DiaChi) ? null : request.DiaChi.Trim(); var ghiChu = string.IsNullOrWhiteSpace(request.GhiChu) ? null : request.GhiChu.Trim();
                if (request.Lat.HasValue != request.Lon.HasValue) throw new Exception("Tọa độ phải có đủ vĩ độ và kinh độ.");
                if (request.Lat.HasValue && !(request.Lat is >= -90 and <= 90 && request.Lon is >= -180 and <= 180 && !(request.Lat == 0 && request.Lon == 0))) throw new Exception("Tọa độ không hợp lệ.");
                if (!request.Lat.HasValue && diaChi == null) throw new Exception("Nhập địa chỉ hoặc ghim vị trí trên bản đồ.");
                if ((diaChi ?? "").Length > 500 || (ghiChu ?? "").Length > 1000) throw new Exception("Địa chỉ hoặc ghi chú quá dài.");
                var tieuDe = string.IsNullOrWhiteSpace(ts.TenTaiSan) ? "Tài sản" : ts.TenTaiSan.Trim(); if (tieuDe.Length > 200) tieuDe = tieuDe[..200];
                var now = DateTime.Now; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                // 17/12/2026: ghi sổ toạ độ chung (HT_VITRI_MACDINH Loai TAISAN + lịch sử _LS)
                REPONSITORY.HETHONG.ViTriDiemSo.Luu(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.TAISAN, ts.Id, tieuDe, diaChi, ghiChu,
                    request.Lat.HasValue ? Math.Round(request.Lat.Value, 6) : null, request.Lon.HasValue ? Math.Round(request.Lon.Value, 6) : null, username);
                // Đóng lời nhắc cập nhật vị trí của tài sản này
                var khoa = "\"Khoa\":\"" + KHOA_NHAC_VITRI + ts.Id + "\"";
                foreach (var x in repo.GetAll(x => x.LoaiNhac == "NHAC" && !x.DaAn && x.Url == URL_NHAC_VITRI && x.NoiDung != null && x.NoiDung.Contains(khoa)).ToList())
                {
                    var n = JsonConvert.DeserializeObject<Dictionary<string, object?>>(x.NoiDung!) ?? new(); n["Tt"] = "XONG"; n["LyDo"] = "Đã cập nhật vị trí";
                    x.NoiDung = JsonConvert.SerializeObject(n); x.DaDoc = true; x.DaAn = true; x.NgayDoc = now; repo.Update(x);
                }
                _unitOfWork.Commit();
                response.Data = "Đã cập nhật vị trí " + tieuDe;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Nhắc người đang giữ cập nhật vị trí (chuông thông báo, nhắc lại mỗi ngày tới khi cập nhật). Trả về số lời nhắc đã gửi</summary>
        public BaseResponse<int> NhacViTri(NhacViTriTaiSanRequest request)
        {
            var response = new BaseResponse<int>();
            try
            {
                var username = _contextAccessor.HttpContext?.User?.Identity?.Name ?? throw new Exception("Chưa đăng nhập.");
                var ds = ViTri(false); if (ds.Error) throw new Exception(ds.Message);
                var chon = request.Ids is { Count: > 0 } ? ds.Data.Where(x => request.Ids.Contains(x.Id)).ToList() : ds.Data.Where(x => !x.CoViTri && !x.NgungDung).ToList();
                chon = chon.Where(x => x.NguoiQuanLyId.HasValue && !x.NguoiNghi).ToList();
                if (chon.Count == 0) throw new Exception("Không có tài sản nào có người đang giữ để nhắc.");
                var nsIds = chon.Select(x => x.NguoiQuanLyId!.Value).Distinct().ToList();
                var ma = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => nsIds.Contains(x.Id)).Select(x => new { x.Id, x.MaNhanSu }).ToList();
                var maDs = ma.Where(x => x.MaNhanSu != null).Select(x => x.MaNhanSu!).ToList();
                var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && maDs.Contains(x.UserName)).Select(x => new { x.Id, x.UserName }).ToList();
                Guid? TaiKhoan(Guid ns) { var m = ma.FirstOrDefault(x => x.Id == ns)?.MaNhanSu; return m == null ? null : tk.FirstOrDefault(x => string.Equals(x.UserName, m, StringComparison.OrdinalIgnoreCase))?.Id; }
                var loiNhan = string.IsNullOrWhiteSpace(request.LoiNhan) ? null : request.LoiNhan.Trim(); if ((loiNhan ?? "").Length > 1000) throw new Exception("Lời nhắn quá dài.");
                var now = DateTime.Now; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); int dem = 0;
                var mo = repo.GetAll(x => x.LoaiNhac == "NHAC" && !x.DaAn && x.Url == URL_NHAC_VITRI).ToList();
                foreach (var x in chon)
                {
                    var nhan = TaiKhoan(x.NguoiQuanLyId!.Value); if (nhan == null) continue;
                    var khoa = KHOA_NHAC_VITRI + x.Id; var tieuDe = "Cập nhật vị trí tài sản: " + (x.TenTaiSan ?? x.MaTaiSan ?? "tài sản"); if (tieuDe.Length > 500) tieuDe = tieuDe[..500];
                    var nd = (x.CoViTri ? "Vị trí đã lâu chưa cập nhật" + (x.SoNgayCapNhat.HasValue ? " (" + x.SoNgayCapNhat + " ngày)" : "") : "Tài sản bạn đang giữ chưa có vị trí") + (string.IsNullOrEmpty(x.MaTaiSan) ? "" : ", mã " + x.MaTaiSan) + ". Hãy mở Tài sản đang quản lý để cập nhật." + (loiNhan == null ? "" : " " + loiNhan);
                    var e = mo.FirstOrDefault(y => y.UserId == nhan && y.NoiDung != null && y.NoiDung.Contains("\"Khoa\":\"" + khoa + "\""));
                    var lan = 1; if (e != null) { var cu = JsonConvert.DeserializeObject<Dictionary<string, object?>>(e.NoiDung!); if (cu != null && int.TryParse(cu.GetValueOrDefault("Lan")?.ToString(), out var l)) lan = l + 1; }
                    var json = JsonConvert.SerializeObject(new { Nd = nd, Kieu = "LAP", Phut = 1440, Tt = "MOI", Khoa = khoa, Lan = lan });
                    if (e == null) repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = x.Id, UserId = nhan.Value, LoaiNhac = "NHAC", TieuDe = tieuDe, NoiDung = json, Url = URL_NHAC_VITRI, MucDo = "warn", NgayNhac = now, NguoiTao = username, NgayTao = now });
                    else { e.TieuDe = tieuDe; e.NoiDung = json; e.DaDoc = false; e.NgayNhac = now; e.NgayDoc = null; repo.Update(e); }
                    dem++;
                }
                if (dem == 0) throw new Exception("Người đang giữ chưa có tài khoản đăng nhập nên chưa nhắc được.");
                _unitOfWork.Commit();
                response.Data = dem;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion

        #region CHUYỂN GIAO TÀI SẢN
        public BaseResponse<string> ChuyenGiaoTaiSan(POSTChuyenGiaoTaiSanRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.TaiSanIds)
                {
                    var chuyengiao = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Find(x => x.Id == id);
                    if (chuyengiao != null)
                    {
                        // Trường hợp này đang quản lý thì next sang Tài sản tiếp theo
                        if (request.NguoiQuanLyId == chuyengiao.NguoiQuanLyId)
                        {
                            continue;
                        }

                        chuyengiao.NguoiQuanLyId = request.NguoiQuanLyId;
                        chuyengiao.NgayDuocGiao = request.NgayGiao;
                        chuyengiao.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        chuyengiao.NgaySua = DateTime.Now;
                        chuyengiao.IsXacNhan = false;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(chuyengiao);

                        //Ghi nhận lịch sử chuyển giao
                        THONGTINTAISAN_CHUYENGIAO lichsu = new THONGTINTAISAN_CHUYENGIAO
                        {
                            Id = Guid.NewGuid(),
                            TaiSanId = id,
                            NguoiQuanLyId = request.NguoiQuanLyId,
                            NgayGiao = request.NgayGiao,
                            IsXacNhan = false,
                            GhiChu = request.GhiChu,
                            NgayTao = DateTime.Now,
                            NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                            NgaySua = DateTime.Now,
                            NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                            IsActived = true,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO>().Add(lichsu);

                        // Thêm tệp đính kèm
                        List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();
                        lstAttachment = MODELS.COMMON.CommonFunc.UploadData(lichsu.Id, _webHostEnvironment.WebRootPath, "CHUYENGIAOTAISAN", request.FolderUpload, false);
                        foreach (var attachment in lstAttachment)
                        {
                            THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM tepDinhKem = new THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM();
                            tepDinhKem.Id = attachment.Id;
                            tepDinhKem.LienKetId = lichsu.Id;
                            tepDinhKem.TenFile = attachment.TenFile;
                            tepDinhKem.TenMoRong = attachment.TenMoRong;
                            tepDinhKem.DoLon = attachment.DoLon.Value;
                            tepDinhKem.Url = attachment.Url;
                            _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>().Add(tepDinhKem);
                        }
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.TaiSanIds);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetListChuyenGiao(POSTChuyenGiaoTaiSanGetListPagingRequest request)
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
                    new SqlParameter("@iTaiSanId", request.TaiSanId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChuyenGiaoTaiSan>()
                    .ExcuteStoredProcedure("sp_THONGTINTAISAN_CHUYENGIAO_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.ListTepDinhKem = GetListTepDinhKemChuyenGiao(x.Id);
                        x.ChuyenGiao_GhiChu = x.GhiChu;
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

        //UPDATE
        public BaseResponse<MODELChuyenGiaoTaiSan> UpdateChuyenGiao(POSTUpdateChuyenGiaoTaiSanRequest request)
        {
            var response = new BaseResponse<MODELChuyenGiaoTaiSan>();
            try
            {
                var update = _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO>()
                    .Find(x => x.Id == request.Id);

                if (update != null)
                {
                    update.GhiChu = request.GhiChu;
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO>().Update(update);


                    // TỆP ĐÍNH KÈM
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "CHUYENGIAOTAISAN", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>().Add(tepDinhKem);
                    }

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELChuyenGiaoTaiSan>(update);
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
        #endregion

        public BaseResponse<string> UpdateAllBarcode()
        {
            var response = new BaseResponse<string>();
            try
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                if (username != "admin" && !global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(_contextAccessor.HttpContext))   // 12/12/2026: + «Toàn quyền như admin»
                {
                    throw new Exception("Chỉ có admin mới được phép thực hiện chức năng này!");
                }

                var listTaiSan = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().GetAll(x => !x.IsDeleted).ToList();
                foreach (var item in listTaiSan)
                {
                    item.BarCode = GenerateBarCode(item.Id);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().Update(item);
                }
                _unitOfWork.Commit();
                response.Data = "Cập nhật mã vạch thành công!";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // PRIVATE FUNC
        List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_TEPDINHKEM>().GetAll(x => x.LienKetId == Id)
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

        List<MODELTepDinhKem> GetListTepDinhKemChuyenGiao(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>().GetAll(x => x.LienKetId == Id)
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

        string GenerateBarCode(Guid TaiSanId)
        {
            // Initialize barcode generator
            using (var generator = new Aspose.BarCode.Generation.BarcodeGenerator(EncodeTypes.Code128, TaiSanId.ToString()))
            {
                // Set parameters
                generator.Parameters.Barcode.XDimension.Pixels = 5;
                generator.Parameters.Border.Width.Pixels = 5;
                generator.Parameters.Barcode.CodeTextParameters.Location = CodeLocation.None;


                // Generate image
                //Bitmap res = generator.GenerateBarCodeImage();

                var directory = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\BARCODE\QUANLYTAISAN\TAISAN\");
                if (!Directory.Exists(directory))
                {
                    Directory.CreateDirectory(directory);
                }
                var PathSaveQRCode = Path.Combine(directory, TaiSanId.ToString() + ".png");

                //CHƯA CÓ THÌ TẠO MÃ
                if (!System.IO.File.Exists(PathSaveQRCode))
                {
                    generator.Save(PathSaveQRCode, BarCodeImageFormat.Png);
                }

                var result = "Files/BARCODE/QUANLYTAISAN/TAISAN" + "/" + TaiSanId.ToString() + ".png";

                return result;
            }
        }

        private List<PostLichSuSuDungTaiSanRequest> GetListLichSuSuDungTaiSan(Guid taiSanId)
        {
            var result = _unitOfWork.GetRepository<PostLichSuSuDungTaiSanRequest>().ExcuteStoredProcedure("sp_THONGTINTAISAN_LICHSUSUDUNG_GetListByTaiSanId", new[]
            {
            new SqlParameter("@iTaiSanId", taiSanId)
        }).Select(x =>
        {
            x.ClientDuAn = new MODELCombobox()
            {
                Value = x.DuAnId.ToString(),
                Text = x.DuAn
            };
            x.ClientNoiLamViec = new MODELCombobox()
            {
                Value = x.NoiLamViecId.ToString(),
                Text = x.NoiLamViec
            };
            return x;
        }).ToList();
            return result;
        }
    }
}
