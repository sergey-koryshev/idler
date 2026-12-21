namespace Idler.Components
{
    using System.Text.RegularExpressions;
    using System.Windows;
    using System.Windows.Controls;
    using System.Windows.Documents;
    using System.Windows.Input;
    using Idler.Components.TextBoxControl;

    public class TextBox : System.Windows.Controls.TextBox
    {
        /// <summary>
        /// Matches the pending word at the start of a suggestion string: leading whitespace,
        /// the first word, plus either one separating space (when more text follows) or all
        /// trailing whitespace (when the word ends the string). Whitespace-only input matches
        /// nothing.
        /// </summary>
        private static readonly Regex RegexToMatchPendingWord = new Regex("^\\s*\\S+(?:\\s(?=\\s*\\S)|\\s*$)");
        private SuggestingTextAdorner suggestingTextAdorner;
        private AdornerLayer adornerLayer;

        public static readonly DependencyProperty RightControlProperty =
            DependencyProperty.Register(nameof(RightControl), typeof(FrameworkElement), typeof(TextBox), new PropertyMetadata(null));

        public FrameworkElement RightControl
        {
            get => (FrameworkElement)GetValue(RightControlProperty);
            set
            {
                SetValue(RightControlProperty, value);
            }
        }

        public static readonly DependencyProperty SuggestingTextProperty =
            DependencyProperty.Register(nameof(SuggestingText), typeof(string), typeof(TextBox), new FrameworkPropertyMetadata(
                    string.Empty,
                    FrameworkPropertyMetadataOptions.AffectsRender,
                    OnSuggestionTextChanged));

        public string SuggestingText
        {
            get => (string)GetValue(SuggestingTextProperty);
            set
            {
                SetValue(SuggestingTextProperty, value);
            }
        }

        public string TextToAccept { get; private set; }

        static TextBox()
        {
            DefaultStyleKeyProperty.OverrideMetadata(typeof(TextBox), new FrameworkPropertyMetadata(typeof(TextBox)));
        }

        /// <summary>
        /// Checks whether the left Ctrl key is currently pressed. Used to determine
        /// whether the user wants to accept the entire suggestion (Ctrl held) or
        /// just the pending word (no modifier). Virtual for testability.
        /// </summary>
        protected virtual bool IsLeftCtrlKeyDown() => Keyboard.IsKeyDown(Key.LeftCtrl);

        protected override void OnTextChanged(TextChangedEventArgs e)
        {
            base.OnTextChanged(e);
            this.UpdateSuggestingTextAdorner();
        }

        protected override void OnGotKeyboardFocus(KeyboardFocusChangedEventArgs e)
        {
            base.OnGotKeyboardFocus(e);
            this.UpdateSuggestingTextAdorner();
        }

        protected override void OnLostKeyboardFocus(KeyboardFocusChangedEventArgs e)
        {
            base.OnLostKeyboardFocus(e);
            this.UpdateSuggestingTextAdorner();
        }

        protected override void OnSelectionChanged(RoutedEventArgs e)
        {
            base.OnSelectionChanged(e);
            this.UpdateSuggestingTextAdorner();
        }

        protected override void OnPreviewKeyDown(KeyEventArgs e)
        {
            base.OnPreviewKeyDown(e);

            if (e.Key == Key.Escape && this.suggestingTextAdorner != null)
            {
                this.ClearSuggestingTextAdorner();
                e.Handled = true;
            }
            else if (e.Key == Key.LeftCtrl)
            {
                this.UpdateSuggestingTextAdorner();
                e.Handled = true;
            }
            else if (e.Key == Key.Right && this.suggestingTextAdorner != null)
            {
                if (this.CaretIndex == this.Text.Length)
                {
                    var currentText = this.Text;
                    this.Text = currentText + this.GetTextToAccept();
                    this.CaretIndex = this.Text.Length;
                    this.ClearSuggestingTextAdorner();
                    e.Handled = true;
                }
            }
        }

        protected override void OnPreviewKeyUp(KeyEventArgs e)
        {
            base.OnPreviewKeyUp(e);

            if (e.Key == Key.LeftCtrl)
            {
                this.UpdateSuggestingTextAdorner();
                e.Handled = true;
            }
        }

        // Drag-and-Drop event handlers are overridden
        // since standard component has built-in logic
        // to handle Drag-and-Drop events and
        // it interferes with another drag operations
        protected override void OnDragEnter(DragEventArgs e) { }

        protected override void OnDragOver(DragEventArgs e) { }

        protected override void OnDragLeave(DragEventArgs e) { }

        private static void OnSuggestionTextChanged(DependencyObject d, DependencyPropertyChangedEventArgs e)
        {
            if (d is TextBox textBox)
            {
                textBox.UpdateSuggestingTextAdorner();
            }
        }

        private string GetTextToAccept()
        {
            if (this.SuggestingText == null)
            {
                return null;
            }

            var suggestingText = this.SuggestingText;
            bool acceptAll = this.IsLeftCtrlKeyDown();
            int wordLength = acceptAll ? suggestingText.Length : GetPendingWordLength(suggestingText);

            return suggestingText.Substring(0, wordLength);
        }

        private void UpdateSuggestingTextVisual()
        {
            this.ClearSuggestingTextAdorner();

            if (this.adornerLayer == null)
            {
                this.adornerLayer = AdornerLayer.GetAdornerLayer(this);

                if (this.adornerLayer == null)
                {
                    return;
                }

                // sometimes adorner layer is unloaded so we have to recreate it again
                // it happens, for example, after waking PC up or just after Lock Screen.
                this.adornerLayer.Unloaded += (s, e) =>
                {
                    this.adornerLayer = AdornerLayer.GetAdornerLayer(this);
                };
            }

            if (string.IsNullOrEmpty(this.SuggestingText) || string.IsNullOrEmpty(this.Text) || !this.IsFocused)
            {
                return;
            }

            this.suggestingTextAdorner = new SuggestingTextAdorner(this);
            this.adornerLayer.Add(suggestingTextAdorner);
        }

        private void ClearSuggestingTextAdorner()
        {
            if (this.suggestingTextAdorner != null)
            {
                this.adornerLayer?.Remove(this.suggestingTextAdorner);
                this.suggestingTextAdorner = null;
            }
        }

        private void UpdateSuggestingTextAdorner()
        {
            this.TextToAccept = this.GetTextToAccept();
            this.UpdateSuggestingTextVisual();
        }

        private static int GetPendingWordLength(string text)
        {
            if (string.IsNullOrEmpty(text))
            {
                return 0;
            }

            var regexMatch = RegexToMatchPendingWord.Match(text);
            return regexMatch.Success ? regexMatch.Length : 0;
        }
    }
}
