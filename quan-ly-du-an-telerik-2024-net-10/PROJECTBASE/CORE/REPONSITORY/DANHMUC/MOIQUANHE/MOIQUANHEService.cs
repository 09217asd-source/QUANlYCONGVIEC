using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.BASE;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DANHMUC.MOIQUANHE
{
    [RegisterClassAsTransient]
    public class MOIQUANHEService : IMOIQUANHEService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public MOIQUANHEService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_MOIQUANHE>().GetAll().OrderBy(x => x.Id).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.MoiQuanHe,
                Value = x.Id.ToString(),
            }).ToList();

            return response;
        }
    }
}
