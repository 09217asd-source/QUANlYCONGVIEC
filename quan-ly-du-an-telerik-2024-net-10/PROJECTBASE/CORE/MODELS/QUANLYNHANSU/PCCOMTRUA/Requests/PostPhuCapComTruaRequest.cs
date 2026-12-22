using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PCCOMTRUA.Requests
{
    public class PostPhuCapComTruaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(ErrorMessage = "Ngày áp dụng không được để trống")]
        public DateTime NgayApDung { get; set; }

        public string? MoTa { get; set; }

        public List<PostPhuCapComTruaChiTietRequest>? ChiTiets { get; set; }
    }

    public class PostPhuCapComTruaRequestValidator : AbstractValidator<PostPhuCapComTruaRequest>
    {
        public PostPhuCapComTruaRequestValidator()
        {
            RuleFor(x => x.NgayApDung).NotEmpty().WithMessage("Ngày áp dụng không được để trống");
        }
    }
}
