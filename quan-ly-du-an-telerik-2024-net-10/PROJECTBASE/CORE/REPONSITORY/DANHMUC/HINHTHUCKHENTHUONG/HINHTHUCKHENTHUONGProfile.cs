using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Dtos;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Requests;

namespace REPONSITORY.DANHMUC.HINHTHUCKHENTHUONG
{
    public class HINHTHUCKHENTHUONGProfile : Profile
    {
        public HINHTHUCKHENTHUONGProfile()
        {
            CreateMap<DM_HINHTHUCKHENTHUONG, MODELHinhThucKhenThuong>();
            CreateMap<MODELHinhThucKhenThuong, DM_HINHTHUCKHENTHUONG>();
            CreateMap<PostHinhThucKhenThuongRequest, DM_HINHTHUCKHENTHUONG>();
            CreateMap<DM_HINHTHUCKHENTHUONG, PostHinhThucKhenThuongRequest>();
        }
    }
}
