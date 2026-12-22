using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.DANHHIEUKHENTHUONG.Dtos;
using MODELS.DANHMUC.DANHHIEUKHENTHUONG.Requests;

namespace REPONSITORY.DANHMUC.DANHHIEUKHENTHUONG
{
    public class DANHHIEUKHENTHUONGProfile : Profile
    {
        public DANHHIEUKHENTHUONGProfile()
        {
            CreateMap<DM_DANHHIEUKHENTHUONG, MODELDanhHieuKhenThuong>();
            CreateMap<MODELDanhHieuKhenThuong, DM_DANHHIEUKHENTHUONG>();
            CreateMap<PostDanhHieuKhenThuongRequest, DM_DANHHIEUKHENTHUONG>();
            CreateMap<DM_DANHHIEUKHENTHUONG, PostDanhHieuKhenThuongRequest>();
        }
    }
}
