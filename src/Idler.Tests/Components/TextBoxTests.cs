namespace Idler.Tests.Components
{
    using System.Threading;
    using FluentAssertions;
    using Idler.Tests.Testing;
    using NUnit.Framework;
    using IdlerTextBox = Idler.Components.TextBox;

    [TestFixture]
    [Apartment(ApartmentState.STA)]
    public class TextBoxTests : TestsBase
    {
        private IdlerTextBox tb;

        [SetUp]
        public void SetUp()
        {
            this.tb = new IdlerTextBox();
        }

        /// <summary>
        /// Verifies that setting <see cref="IdlerTextBox.SuggestingText"/> recomputes <see cref="IdlerTextBox.TextToAccept"/>
        /// synchronously via the DP callback. Without Ctrl held, only the first word plus trailing space is accepted;
        /// single-word and single-char suggestions are returned in full; leading whitespace is preserved as part of the match.
        /// </summary>
        [TestCase("hello", "hello")]
        [TestCase("hello world", "hello ")]
        [TestCase("one two three", "one ")]
        [TestCase("a", "a")]
        [TestCase("  hello", "  hello")]
        [TestCase("  test  ", "  test  ")]
        [TestCase("  one  two", "  one ")]
        public void TextToAccept_SetSuggestion_ReturnsExpected(string suggestion, string expected)
        {
            this.tb.SuggestingText = suggestion;

            this.tb.TextToAccept.Should().Be(expected);
        }

        /// <summary>
        /// Verifies that clearing the suggestion after a non-empty value resets <see cref="IdlerTextBox.TextToAccept"/>
        /// to the clear value (null or empty), so a previously non-empty suggestion does not linger.
        /// </summary>
        [TestCase(null)]
        [TestCase("")]
        public void TextToAccept_ClearAfterNonEmpty_Resets(string clearValue)
        {
            this.tb.SuggestingText = "abc";
            this.tb.SuggestingText = clearValue;

            this.tb.TextToAccept.Should().Be(clearValue);
        }

        /// <summary>
        /// Verifies the Ctrl-key branch via <see cref="CtrlTextBox"/>: with Ctrl held the whole suggestion is accepted;
        /// without Ctrl, acceptance falls back to the first word plus trailing space.
        /// </summary>
        [TestCase(true, "hello world")]
        [TestCase(false, "hello ")]
        public void TextToAccept_CtrlSimulation_ReturnsExpected(bool ctrlHeld, string expected)
        {
            var ctrlBox = new CtrlTextBox { CtrlHeld = ctrlHeld };
            ctrlBox.SuggestingText = "hello world";

            ctrlBox.TextToAccept.Should().Be(expected);
        }

        /// <summary>
        /// Test double simulating the left Ctrl key: overrides IsLeftCtrlKeyDown so the accept-all
        /// branch is testable deterministically without hardware input.
        /// </summary>
        private sealed class CtrlTextBox : IdlerTextBox
        {
            public bool CtrlHeld;

            protected override bool IsLeftCtrlKeyDown() => this.CtrlHeld;
        }
    }
}
