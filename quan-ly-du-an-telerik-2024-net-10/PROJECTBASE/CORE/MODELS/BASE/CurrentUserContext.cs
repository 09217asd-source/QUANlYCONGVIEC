namespace MODELS
{
    public class CurrentUserContext
    {
        public Guid UserId { get; set; }
        public bool IsTruongPhong { get; set; }
        public bool IsAdmin { get; set; }
    }
}
