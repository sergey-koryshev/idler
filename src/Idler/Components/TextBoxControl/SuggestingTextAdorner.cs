namespace Idler.Components.TextBoxControl
{
    using System;
    using System.Globalization;
    using System.Windows;
    using System.Windows.Documents;
    using System.Windows.Media;

    public class SuggestingTextAdorner: Adorner
    {
        private const double iconSize = 9;
        private const double iconGap = 4;
        private const string iconResourceName = "RightArrowIcon";
        private const double adornerGap = 2;

        private readonly Brush brush;

        public SuggestingTextAdorner(TextBox textBox) : base(textBox)
        {
            this.IsHitTestVisible = false;
            this.SnapsToDevicePixels = true;
            this.brush = new SolidColorBrush(Color.FromRgb(146, 146, 146));
        }

        protected override void OnRender(DrawingContext drawingContext)
        {
            base.OnRender(drawingContext);

            var textBox = this.AdornedElement as TextBox;

            if (textBox == null || string.IsNullOrEmpty(textBox.Text) || string.IsNullOrEmpty(textBox.SuggestingText) || string.IsNullOrEmpty(textBox.TextToAccept) || !textBox.IsFocused )
            {
                return;
            }

            // type face to mimic textbox's style
            var typeface = new Typeface(
                textBox.FontFamily,
                textBox.FontStyle,
                textBox.FontWeight,
                textBox.FontStretch);

            var dpi = VisualTreeHelper.GetDpi(textBox).PixelsPerDip;
            var culture = CultureInfo.CurrentUICulture;

            // formattuing existing text
            var formattedText = new FormattedText(
                textBox.Text,
                culture,
                textBox.FlowDirection,
                typeface,
                textBox.FontSize,
                textBox.Foreground,
                dpi);

            double x = formattedText.WidthIncludingTrailingWhitespace + textBox.Padding.Left + textBox.BorderThickness.Left + adornerGap;
            double y = (textBox.ActualHeight - formattedText.Height) / 2;
            var availableWidth = Math.Max(0, textBox.ActualWidth - textBox.BorderThickness.Right - textBox.Padding.Right - x);

            var icon = Application.Current.Resources[iconResourceName] as DrawingImage;
            var maxTextWidth = icon == null ? availableWidth : Math.Max(0, availableWidth - (iconGap + iconSize));

            // only render text to accept if there is available space
            if (maxTextWidth == 0)
            {
                return;
            }

            // formatting text to accept
            var formattedTextToAccept = new FormattedText(
                textBox.TextToAccept,
                culture,
                textBox.FlowDirection,
                typeface,
                textBox.FontSize,
                this.brush,
                dpi)
            {
                MaxLineCount = 1,
                MaxTextWidth = maxTextWidth,
                Trimming = TextTrimming.CharacterEllipsis
            };

            // limit space to text box's size
            drawingContext.PushClip(new RectangleGeometry(new Rect(0, 0, textBox.ActualWidth, textBox.ActualHeight)));

            // render text to accept
            drawingContext.DrawText(formattedTextToAccept, new Point(x, y));

            // render icon if available
            if (icon != null)
            {
                double arrowX = x + formattedTextToAccept.WidthIncludingTrailingWhitespace + iconGap;
                double arrowY = (textBox.ActualHeight - formattedText.Height) / 2;
                drawingContext.DrawImage(icon, new Rect(arrowX, arrowY + iconSize / 2, iconSize, iconSize));
            }

            // render remaining text if it exists
            if (!textBox.TextToAccept.Equals(textBox.SuggestingText))
            {
                // need to recalculate available space
                double offsetAfterTextToAccept = formattedTextToAccept.WidthIncludingTrailingWhitespace;
                if (icon != null)
                {
                    offsetAfterTextToAccept += iconGap + iconSize + iconGap;
                }

                double remainingMaxWidth = Math.Max(0, availableWidth - offsetAfterTextToAccept);
                if (remainingMaxWidth > 0)
                {
                    var remainingText = textBox.SuggestingText.Substring(textBox.TextToAccept.Length,
                        textBox.SuggestingText.Length - textBox.TextToAccept.Length);
                    var formattedRemainingText = new FormattedText(
                        remainingText,
                        culture,
                        textBox.FlowDirection,
                        typeface,
                        textBox.FontSize,
                        this.brush,
                        dpi)
                    {
                        MaxLineCount = 1,
                        MaxTextWidth = remainingMaxWidth,
                        Trimming = TextTrimming.CharacterEllipsis
                    };

                    double remainingTextX = x + formattedTextToAccept.WidthIncludingTrailingWhitespace;
                    if (icon != null)
                    {
                        remainingTextX += iconGap + iconSize + iconGap;
                    }

                    double remainingTextY = (textBox.ActualHeight - formattedText.Height) / 2;

                    drawingContext.DrawText(formattedRemainingText, new Point(remainingTextX, remainingTextY));
                }
            }

            drawingContext.Pop();
        }
    }
}
