using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCXANGXE.Requests
{
    public class PostPhuCapXangXeRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Ngày áp dụng không được để trống")]
        public DateTime NgayApDung { get; set; }

        public string? MoTa { get; set; }

        public List<PostPhuCapXangXeChiTietRequest>? ChiTiets { get; set; }
    }

    public class PostPhuCapXangXeRequestValidator : AbstractValidator<PostPhuCapXangXeRequest>
    {
        public PostPhuCapXangXeRequestValidator()
        {
            RuleFor(x => x.NgayApDung).NotEmpty().WithMessage("Ngày áp dụng không được để trống");
        }
    }
}
