using AutoMapper;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;

public class DANGKYLICHCONGTAC_THANHPHANProfile : Profile
{
    public DANGKYLICHCONGTAC_THANHPHANProfile()
    {

        CreateMap<ENTITIES.DBContent.DANGKYLICHCONGTAC, MODELDangKyLichCongTac_ThanhPhan>();

        CreateMap<MODELDangKyLichCongTac_ThanhPhan, ENTITIES.DBContent.DANGKYLICHCONGTAC>();


        CreateMap<PostDangKyLichCongTac_ThanhPhanRequest, ENTITIES.DBContent.DANGKYLICHCONGTAC>();



        CreateMap<ENTITIES.DBContent.DANGKYLICHCONGTAC, PostDangKyLichCongTac_ThanhPhanRequest>()
            .ForMember(dest => dest.ThanhPhanId, opt => opt.Ignore());


        CreateMap<PostDangKyLichCongTac_ThanhPhanRequest, ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>()
            .ForMember(dest => dest.ThanhPhanId, opt => opt.MapFrom(src => src.ThanhPhanId));

        CreateMap<PostDangKyLichCongTac_ThanhPhanRequest, List<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>>()
            .ConvertUsing((src, dest) =>
            {
                return src.ThanhPhanId?.Select(id => new ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN
                {
                    Id = Guid.NewGuid(),
                    ThanhPhanId = id,


                }).ToList() ?? new List<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>();
            });
    }
}
