namespace BE.Helper
{
    public static class License
    {
        public enum AsposeLicenseType
        {
            Word,
            Excel,
            PDF,
            BarCode
        }

        public static void SetLicense(AsposeLicenseType licType)
        {
            string LData = (System.Environment.GetEnvironmentVariable("SMARTBEE_ASPOSE_LICENSE") ?? string.Empty);
            using (Stream stream = new MemoryStream(Convert.FromBase64String(LData)))
            {
                stream.Seek(0, SeekOrigin.Begin);
                switch (licType)
                {
                    case AsposeLicenseType.Word:
                        new Aspose.Words.License().SetLicense(stream);
                        break;
                    case AsposeLicenseType.Excel:
                        new Aspose.Cells.License().SetLicense(stream);
                        break;
                    case AsposeLicenseType.PDF:
                        new Aspose.Pdf.License().SetLicense(stream);
                        break;
                    case AsposeLicenseType.BarCode:
                        new Aspose.BarCode.License().SetLicense(stream);
                        break;
                    default:
                        break;
                }
            }
        }
    }
}
