using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CHUDAUTU.Dtos;
using MODELS.DANHMUC.CHUDAUTU.Requests;

namespace REPONSITORY.DANHMUC.CHUDAUTU
{
    [RegisterClassAsTransient]
    public class CHUDAUTUService : ICHUDAUTUService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public CHUDAUTUService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // ===== Phase 21 (30/11/2026): danh mục khách hàng dùng chung — chống trùng theo tên chuẩn hoá + MST =====
        // Khoá so trùng: bỏ tiền tố "MÃ - ", bỏ dấu, chữ thường, chỉ giữ chữ/số ("Sở  Nội vụ - An Giang" ≡ "SỞ NỘI VỤ AN GIANG").
        public static string KhoaTen(string? s)
        {
            s = (s ?? "").Trim();
            var m = System.Text.RegularExpressions.Regex.Match(s, @"^([A-Za-z0-9_\.]{2,20})\s+-\s+(.+)$");
            if (m.Success) s = m.Groups[2].Value;
            s = s.Replace('đ', 'd').Replace('Đ', 'D').Normalize(System.Text.NormalizationForm.FormD);
            var sb = new System.Text.StringBuilder();
            foreach (var ch in s)
            {
                if (System.Globalization.CharUnicodeInfo.GetUnicodeCategory(ch) == System.Globalization.UnicodeCategory.NonSpacingMark) continue;
                var c = char.ToLowerInvariant(ch); if (char.IsLetterOrDigit(c)) sb.Append(c);
            }
            return sb.ToString();
        }
        private void KiemTraTrung(Guid id, string? ma, string? ten, string? mst)
        {
            var k = KhoaTen(ten); var mstChuan = (mst ?? "").Trim(); var maChuan = (ma ?? "").Trim();
            var ds = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().GetAll(x => !x.IsDeleted && x.Id != id)
                .Select(x => new { x.Id, x.MaToChuc, x.TenToChuc, x.MaSoThue }).ToList();
            var trung = ds.FirstOrDefault(x => k.Length > 0 && KhoaTen(x.TenToChuc) == k)
                ?? ds.FirstOrDefault(x => mstChuan.Length > 0 && string.Equals((x.MaSoThue ?? "").Trim(), mstChuan, StringComparison.OrdinalIgnoreCase))
                ?? ds.FirstOrDefault(x => maChuan.Length > 0 && string.Equals((x.MaToChuc ?? "").Trim(), maChuan, StringComparison.OrdinalIgnoreCase));
            if (trung != null) throw new Exception("Khách hàng đã có: «" + trung.TenToChuc + "»" + (string.IsNullOrWhiteSpace(trung.MaSoThue) ? "" : " (MST " + trung.MaSoThue + ")") + " — chọn khách có sẵn hoặc dùng Gộp.");
        }
        private int DemDangDung(Guid id)
        {
            return _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => x.ChuDauTuId == id && !x.IsDeleted).Count()
                 + _unitOfWork.GetRepository<ENTITIES.DBContent.KH_COHOI>().GetAll(x => x.ChuDauTuId == id).Count()
                 + _unitOfWork.GetRepository<ENTITIES.DBContent.KT_HOADON>().GetAll(x => x.ChuDauTuId == id && !x.IsDeleted).Count();
        }
        public BaseResponse<string> Gop(Guid idCu, Guid idMoi, string? lyDo)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (idCu == Guid.Empty || idMoi == Guid.Empty || idCu == idMoi) throw new Exception("Chọn khách cần gộp và khách giữ lại (khác nhau).");
                var kq = _unitOfWork.GetRepository<MODELKetQuaGopKhach>().ExcuteStoredProcedure("sp_KH_GopKhachHang",
                    new[] { new SqlParameter("@iIdCu", idCu), new SqlParameter("@iIdMoi", idMoi), new SqlParameter("@iNguoi", _contextAccessor.HttpContext?.User?.Identity?.Name ?? ""), new SqlParameter("@iLyDo", (object?)lyDo ?? DBNull.Value) }).ToList();
                response.Data = "Đã gộp — chuyển " + (kq.FirstOrDefault()?.SoThamChieu ?? 0) + " tham chiếu sang khách giữ lại.";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // Phase 21b: logo / tên đơn vị hiển thị của khách (bảng riêng — chưa có bảng thì trả rỗng, màn hình vẫn chạy)
        public BaseResponse<List<MODELKhachLogo>> LogoList(string? ids)
        {
            var response = new BaseResponse<List<MODELKhachLogo>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELKhachLogo>().ExcuteStoredProcedure("sp_KH_Logo_DanhSach",
                    new[] { new SqlParameter("@iIds", string.IsNullOrWhiteSpace(ids) ? DBNull.Value : ids) }).ToList();
            }
            catch (Exception ex) { response.Data = new List<MODELKhachLogo>(); response.Message = ex.Message; }
            return response;
        }
        // Khách (tên + logo/tên viết tắt) của từng dự án — cho thẻ dự án; không có logo vẫn trả tên để vẽ huy hiệu chữ
        public BaseResponse<List<MODELKhachLogoDuAn>> LogoTheoDuAn(string? duAnIds)
        {
            var response = new BaseResponse<List<MODELKhachLogoDuAn>>();
            try
            {
                var ids = (duAnIds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                    .Select(x => Guid.TryParse(x, out var g) ? g : Guid.Empty).Where(g => g != Guid.Empty).Distinct().Take(500).ToList();
                if (ids.Count == 0) { response.Data = new List<MODELKhachLogoDuAn>(); return response; }
                var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => ids.Contains(x.Id) && x.ChuDauTuId != null)
                    .Select(x => new { x.Id, x.ChuDauTuId }).ToList();
                var khIds = da.Select(x => x.ChuDauTuId!.Value).Distinct().ToList();
                var ten = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().GetAll(x => khIds.Contains(x.Id) && !x.IsDeleted)
                    .Select(x => new { x.Id, x.TenToChuc }).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
                var logo = khIds.Count == 0 ? new Dictionary<Guid, MODELKhachLogo>() : (LogoList(string.Join(",", khIds)).Data ?? new List<MODELKhachLogo>()).GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
                response.Data = da.Where(x => ten.ContainsKey(x.ChuDauTuId!.Value)).Select(x =>
                {
                    var k = x.ChuDauTuId!.Value; logo.TryGetValue(k, out var l);
                    return new MODELKhachLogoDuAn { DuAnId = x.Id, ChuDauTuId = k, TenToChuc = ten[k], Logo = l?.Logo, TenVietTat = l?.TenVietTat };
                }).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
        public BaseResponse<string> LogoLuu(KhachLogoLuuRequest r)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (r == null || r.Id == Guid.Empty) throw new Exception("Chưa chọn khách hàng.");
                var logo = string.IsNullOrWhiteSpace(r.Logo) ? null : r.Logo.Trim();
                _unitOfWork.GetRepository<MODELKhachLogoLuu>().ExcuteStoredProcedure("sp_KH_Logo_Luu", new[] {
                    new SqlParameter("@iId", r.Id), new SqlParameter("@iLogo", (object?)logo ?? DBNull.Value),
                    new SqlParameter("@iTenVietTat", (object?)r.TenVietTat ?? DBNull.Value), new SqlParameter("@iXoaLogo", r.XoaLogo),
                    new SqlParameter("@iNguoi", _contextAccessor.HttpContext?.User?.Identity?.Name ?? "") }).ToList();
                response.Data = "Đã lưu";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        //GET LIST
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
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChuDauTu>().ExcuteStoredProcedure("sp_DM_CHUDAUTU_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELChuDauTu> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELChuDauTu>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }

                var result = _mapper.Map<MODELChuDauTu>(data);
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
        public BaseResponse<POSTChuDauTuRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTChuDauTuRequest>();
            try
            {
                var result = new POSTChuDauTuRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTChuDauTuRequest>(data);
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
        public BaseResponse<MODELChuDauTu> Insert(POSTChuDauTuRequest request)
        {
            var response = new BaseResponse<MODELChuDauTu>();
            try
            {
                KiemTraTrung(request.Id, request.MaToChuc, request.TenToChuc, request.MaSoThue);

                var add = _mapper.Map<ENTITIES.DBContent.DM_CHUDAUTU>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELChuDauTu>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        //UPDATE
        public BaseResponse<MODELChuDauTu> Update(POSTChuDauTuRequest request)
        {
            var response = new BaseResponse<MODELChuDauTu>();
            try
            {
                KiemTraTrung(request.Id, request.MaToChuc, request.TenToChuc, request.MaSoThue);

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                var tenCu = update.TenToChuc;
                _mapper.Map(request, update);
                // Phase 21: đổi tên khách → cập nhật tên hiển thị trên mọi dự án của khách (cột chữ dùng cho báo cáo)
                if (!string.Equals(tenCu, update.TenToChuc, StringComparison.Ordinal))
                    foreach (var da in _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => x.ChuDauTuId == update.Id).ToList())
                    { da.ChuDauTu = update.TenToChuc?.Length > 500 ? update.TenToChuc[..500] : update.TenToChuc; _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Update(da); }
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELChuDauTu>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == id);
                    if (delete == null)
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                    // Phase 21: không xoá khách đang dùng — dùng "Gộp vào" khách khác để chuyển tham chiếu
                    var dangDung = DemDangDung(id);
                    if (dangDung > 0) throw new Exception("Khách «" + delete.TenToChuc + "» đang dùng ở " + dangDung + " dự án / cơ hội / hoá đơn — hãy Gộp vào khách khác thay vì xoá.");

                    delete.IsDeleted = true;
                    delete.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Update(delete);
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_ChuDauTu_GetAll")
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
    }
}
