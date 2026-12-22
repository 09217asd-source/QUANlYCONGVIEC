using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests;

namespace REPONSITORY.QUANLYNHANSU.KHENTHUONGKYLUAT
{
    public class KHENTHUONGKYLUATProfile : Profile
    {
        public KHENTHUONGKYLUATProfile()
        {
            CreateMap<NHANSU_QUANLYKHENTHUONGKYLUAT, MODELKhenThuongKyLuat>();
            CreateMap<MODELKhenThuongKyLuat, NHANSU_QUANLYKHENTHUONGKYLUAT>();
            CreateMap<PostKhenThuongKyLuatRequest, NHANSU_QUANLYKHENTHUONGKYLUAT>();
            CreateMap<NHANSU_QUANLYKHENTHUONGKYLUAT, PostKhenThuongKyLuatRequest>();
        }
    }
}
