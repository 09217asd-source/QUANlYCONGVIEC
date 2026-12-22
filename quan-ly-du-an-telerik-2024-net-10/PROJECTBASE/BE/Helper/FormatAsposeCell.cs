using Aspose.Cells;
namespace BE.Helper
{
    public class FormatAsposeCell
    {
        public static void FormatTextAlignCenterRange(ref Aspose.Cells.Range range)
        {
            Style style = new Style();
            style.VerticalAlignment = TextAlignmentType.Center;
            style.HorizontalAlignment = TextAlignmentType.Center;
            StyleFlag flag = new StyleFlag();
            flag.VerticalAlignment = true;
            flag.HorizontalAlignment = true;
            range.ApplyStyle(style, flag);
        }

        public static void FormatTextAlignFooter(ref Aspose.Cells.Range range)
        {
            Style style = new Style();
            style.Font.IsBold = true;
            style.VerticalAlignment = TextAlignmentType.Center;
            style.HorizontalAlignment = TextAlignmentType.Center;
            StyleFlag flag = new StyleFlag();
            flag.VerticalAlignment = true;
            flag.HorizontalAlignment = true;
            range.ApplyStyle(style, flag);
        }

        public static void FormatTextAlignLeftRange(ref Aspose.Cells.Range range)
        {
            Style style = new Style();
            style.VerticalAlignment = TextAlignmentType.Left;
            style.HorizontalAlignment = TextAlignmentType.Left;
            style.Font.IsBold = true;
            style.Borders[BorderType.TopBorder].LineStyle = CellBorderType.Thin;
            style.Borders[BorderType.LeftBorder].LineStyle = CellBorderType.Thin;
            style.Borders[BorderType.BottomBorder].LineStyle = CellBorderType.Thin;
            style.Borders[BorderType.RightBorder].LineStyle = CellBorderType.Thin;
            StyleFlag flag = new StyleFlag();
            flag.Borders = true;
            flag.VerticalAlignment = true;
            flag.HorizontalAlignment = true;
            range.ApplyStyle(style, flag);
        }
    }
}
