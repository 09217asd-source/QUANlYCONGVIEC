using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHOSO.Dtos;
using MODELS.DUAN.CAYHOSODUAN.Dtos;
using MODELS.DUAN.CAYHOSODUAN.Requests;

namespace REPONSITORY.DUAN.CAYHOSODUAN
{
    [RegisterClassAsTransient]
    public class CAYHOSODUANService : ICAYHOSODUANService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;

        public CAYHOSODUANService(IUnitOfWork unitOfWork, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        //GET LIST DUAN
        public BaseResponse<GetListPagingResponse> GetListDuAn(GetListPagingRequest request)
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
                    new SqlParameter("@iTextSearch", string.IsNullOrEmpty(request.TextSearch) ? DBNull.Value : (object)request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELCayHoSoDuAn_DuAn>()
                    .ExcuteStoredProcedure("sp_DUAN_CAYHOSODUAN_GetListDuAn", parameters)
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

        //GET LIST LOAIHOSO BY DUANID
        public BaseResponse<GetListPagingResponse> GetListLoaiHoSoByDuAnId(POSTGetListLoaiHoSoByDuAnIdRequest request)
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
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTextSearch", string.IsNullOrEmpty(request.TextSearch) ? DBNull.Value : (object)request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELLoaiHoSo>()
                    .ExcuteStoredProcedure("sp_DUAN_CAYHOSODUAN_GetListLoaiHoSoByDuAnId", parameters)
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

        //GET LIST TEPDINHKEM BY HOSODUANID + LOAIHOSOID
        public BaseResponse<GetListPagingResponse> GetListTaiLieu(POSTGetListTaiLieuPagingRequest request)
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
                new SqlParameter("@iDuAnId", request.DuAnId),
                new SqlParameter("@iLoaiHoSoId", request.LoaiHoSoId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELCayHoSoDuAn_TaiLieu_SP>()
                    .ExcuteStoredProcedure("sp_DUAN_CAYHOSODUAN_GetListTaiLieu", parameters)
                    .ToList();

                var items = result.Select(x => new MODELCayHoSoDuAn_TaiLieu
                {
                    Id = x.Id,
                    BieuMauId = x.BieuMauId,
                    TenBieuMau = x.TenBieuMau,
                    GhiChu = x.GhiChu,
                    TepDinhKem = _mapper.Map<MODELTepDinhKem>(x),
                    TepDinhKemBieuMau = new MODELTepDinhKem
                    {
                        TenTapTinFull = x.TenTapTinFullBieuMau,
                        Url = x.UrlBieuMau
                    },
                    LoaiHoSo = x.LoaiHoSo
                }).ToList();
                items.ForEach(x =>
                {
                    x.TepDinhKem.TenTapTinFull = x.TepDinhKem.TenFile + x.TepDinhKem.TenMoRong;
                });
                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = items,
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

        // TOÀN BỘ TỆP CỦA DỰ ÁN – gom từ mọi chức năng có đính kèm, chỉ lấy nguồn mà người dùng được xem.
        // Một nguồn lỗi thì bỏ qua nguồn đó, không làm mất các nguồn còn lại.
        public BaseResponse<List<MODELCayHoSoDuAn_Tep>> GetTatCaTep(POSTGetListTaiLieuPagingRequest request, Func<string, bool> duocXem, bool duocXoaHoSo)
        {
            var response = new BaseResponse<List<MODELCayHoSoDuAn_Tep>> { Data = new List<MODELCayHoSoDuAn_Tep>() };
            if (!request.DuAnId.HasValue)
            {
                response.Error = true;
                response.Message = "Chưa chọn dự án";
                return response;
            }
            var duAnId = request.DuAnId.Value;
            var soNguon = 0;

            void Them(string nguon, string tenNguon, string[] quyen, Func<IQueryable<MODELCayHoSoDuAn_Tep>> lay)
            {
                if (!quyen.Any(duocXem)) return;
                try
                {
                    var ds = lay().ToList();
                    ds.ForEach(x => { x.Nguon = nguon; x.TenNguon = tenNguon; x.DuocXoa = nguon == "HOSO" && duocXoaHoSo; });
                    response.Data.AddRange(ds);
                    soNguon++;
                }
                catch (Exception ex)
                {
                    response.Message = string.IsNullOrEmpty(response.Message) ? $"{nguon}: {ex.Message}" : $"{response.Message} | {nguon}: {ex.Message}";
                }
            }

            IQueryable<T> Bang<T>() where T : class => _unitOfWork.GetRepository<T>().GetAll();

            Them("HOSO", "Hồ sơ dự án", new[] { "cayhosoduancontroller", "hosoduancontroller" }, () =>
                from t in Bang<DUAN_HOSODUAN_TEPDINHKEM>()
                join c in Bang<DUAN_HOSODUAN>() on t.LienKetId equals c.Id
                join l in Bang<DM_LOAIHOSO>() on c.LoaiHoSoId equals l.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = l.TenGoi, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, GhiChu = t.GhiChu, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("CONGVIEC", "Công việc", new[] { "quanlycongvieccontroller" }, () =>
                from t in Bang<DUAN_QUANLYCONGVIEC_TEPDINHKEM>()
                join c in Bang<DUAN_QUANLYCONGVIEC>() on t.LienKetId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.TenCongViec, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("KIEMTHU", "Kiểm thử, lỗi", new[] { "quanlycongvieccontroller", "quanlycongviec_loicontroller" }, () =>
                from t in Bang<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>()
                join c in Bang<DUAN_QUANLYCONGVIEC_LOI>() on t.LienKetId equals c.Id
                join v in Bang<DUAN_QUANLYCONGVIEC>() on c.CongViecId equals v.Id
                where v.DuAnId == duAnId && !c.IsDeleted && !v.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.TenGoi, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("YEUCAU", "Nội dung yêu cầu", new[] { "noidungyeucaucontroller" }, () =>
                from t in Bang<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>()
                join c in Bang<DUAN_NOIDUNGYEUCAU>() on t.LienKetId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.PhanHe, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("VANBAN", "Văn bản", new[] { "quanlyvanbancontroller", "quanlyvanbandencontroller", "quanlyvanbandicontroller" }, () =>
                from t in Bang<DUAN_QUANLYVANBAN_TEPDINHKEM>()
                join c in Bang<DUAN_QUANLYVANBAN>() on t.LienKetQLVBId equals c.Id
                where c.DuAnId == duAnId && !c.isDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.SoVanBan, GhiChu = c.NoiDung, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("YKIEN", "Ý kiến phòng ban", new[] { "cayduancontroller", "cayhosoduancontroller" }, () =>
                from t in Bang<DUAN_YKIENPHONGBAN_DINHKEM>()
                join c in Bang<DUAN_YKIENPHONGBAN>() on t.LienKetId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.PhanHe, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("CHIPHI", "Chi phí dự án", new[] { "cayduan_chiphicontroller", "chiphiduancontroller" }, () =>
                from t in Bang<DUAN_CAYDUAN_CHIPHI_DINHKEM>()
                join c in Bang<DUAN_CAYDUAN_CHIPHI>() on t.LienKetId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.GhiChu, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("CHIPHI", "Chi phí dự án", new[] { "chiphiduancontroller" }, () =>
                from t in Bang<DUAN_CHIPHI_TUCHI_DINHKEM>()
                join c in Bang<DUAN_CHIPHI_TUCHI>() on t.LienKetId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.NoiDungChi, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = t.Url, Ngay = c.NgayChi, Nguoi = c.NguoiTao });

            Them("CHI", "Phiếu chi", new[] { "quanlychicontroller" }, () =>
                from t in Bang<TAICHINH_QUANLYCHI_DINHKEM>()
                join c in Bang<TAICHINH_QUANLYCHI>() on t.QuanLyChiId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.SoPhieu, GhiChu = c.NoiDungChi, TenFile = t.TenTapTin, TenMoRong = t.MoRong, DoLon = t.KichThuoc ?? 0, Url = t.URL, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            Them("THU", "Phiếu thu", new[] { "quanlythucontroller" }, () =>
                from t in Bang<TAICHINH_QUANLYTHU_DINHKEM>()
                join c in Bang<TAICHINH_QUANLYTHU>() on t.QuanLyThuId equals c.Id
                where c.DuAnId == duAnId && !c.IsDeleted
                select new MODELCayHoSoDuAn_Tep { Id = t.Id, NoiDinhKem = c.SoPhieu, GhiChu = c.NoiDungThu, TenFile = t.TenTapTin, TenMoRong = t.MoRong, DoLon = t.KichThuoc ?? 0, Url = t.URL, Ngay = c.NgayTao, Nguoi = c.NguoiTao });

            response.Data = response.Data.OrderByDescending(x => x.Ngay).ThenBy(x => x.TenFile).ToList();
            response.Error = soNguon == 0 && !string.IsNullOrEmpty(response.Message);
            return response;
        }
    }
}
