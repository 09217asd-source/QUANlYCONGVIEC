using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.BASE;

namespace REPONSITORY.DANHMUC.CHUNGLOAITAISAN
{
    [RegisterClassAsTransient]
    public class ChungLoaiTaiSanService : IChungLoaiTaiSanService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public ChungLoaiTaiSanService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUNGLOAITAISAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
    
        // ===== Danh mục gọn (30/11/2026): danh sách / lưu / xóa mềm =====
        private string TenNguoiDung => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";

        public BaseResponse<List<DMChungLoaiTaiSanRow>> DanhSach()
        {
            var response = new BaseResponse<List<DMChungLoaiTaiSanRow>>();
            try
            {
                var dem = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAISAN>().GetAll(x => !x.IsDeleted && x.ChungLoaiTaiSanId != null)
                    .ToList().GroupBy(x => x.ChungLoaiTaiSanId!.Value).ToDictionary(g => g.Key, g => g.Count());
                response.Data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUNGLOAITAISAN>().GetAll(x => !x.IsDeleted).ToList()
                    .OrderBy(x => x.Ma)
                    .Select(x => new DMChungLoaiTaiSanRow
                    {
                        Id = x.Id, Ma = x.Ma, TenGoi = x.TenGoi, MoTa = x.MoTa, IsActived = x.IsActived,
                        SoLoai = dem.TryGetValue(x.Id, out var n) ? n : 0
                    }).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<DMChungLoaiTaiSanRow> Luu(DMChungLoaiTaiSanRow request)
        {
            var response = new BaseResponse<DMChungLoaiTaiSanRow>();
            try
            {
                if (string.IsNullOrWhiteSpace(request.Ma)) throw new Exception("Mã không được để trống");
                if (string.IsNullOrWhiteSpace(request.TenGoi)) throw new Exception("Tên gọi không được để trống");
                var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUNGLOAITAISAN>();
                var ma = request.Ma.Trim();
                if (repo.GetAll(x => !x.IsDeleted && x.Id != request.Id && x.Ma == ma).Any()) throw new Exception("Mã đã tồn tại");
                var e = request.Id == Guid.Empty ? null : repo.Find(x => x.Id == request.Id && !x.IsDeleted);
                bool moi = e == null;
                if (moi)
                {
                    if (request.Id != Guid.Empty) throw new Exception("Không tìm thấy dữ liệu");
                    e = new ENTITIES.DBContent.DM_CHUNGLOAITAISAN { Id = Guid.NewGuid(), NgayTao = DateTime.Now, NguoiTao = TenNguoiDung };
                }
                e.Ma = ma; e.TenGoi = request.TenGoi.Trim(); e.MoTa = request.MoTa?.Trim(); e.IsActived = request.IsActived;
                e.NgaySua = DateTime.Now; e.NguoiSua = TenNguoiDung;
                if (moi) repo.Add(e); else repo.Update(e);
                _unitOfWork.Commit();
                request.Id = e.Id; request.Ma = ma;
                response.Data = request;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> Xoa(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (_unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAISAN>().GetAll(x => !x.IsDeleted && x.ChungLoaiTaiSanId == request.Id).Any())
                    throw new Exception("Chủng loại đang có loại tài sản, không xóa được — hãy ngừng sử dụng thay vì xóa");
                var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUNGLOAITAISAN>();
                var e = repo.Find(x => x.Id == request.Id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dữ liệu");
                e.IsDeleted = true; e.NgayXoa = DateTime.Now; e.NguoiXoa = TenNguoiDung;
                repo.Update(e); _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
