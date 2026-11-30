using GitSnitch.CommandLine;
using Xunit;

namespace GitSnitch.Tests;

public sealed class CliArgumentParserTests
{
    [Fact]
    public void DefaultFormat_IsText() => Assert.Equal(OutputFormat.Text, CliArgumentParser.Parse(new[] { "file.cs" }).Format);

    [Fact]
    public void Parser_PreservesOptions()
    {
        var options = CliArgumentParser.Parse(new[] { "--format", "json", "--author", "Alice", "--sort", "lines", "--commits", "-w", "--", "-file.cs" });
        Assert.Equal(OutputFormat.Json, options.Format);
        Assert.Equal("Alice", options.AuthorFilter);
        Assert.Equal("lines", options.SortBy);
        Assert.Equal("-file.cs", options.FilePath);
        Assert.True(options.IncludeCommits);
        Assert.True(options.IgnoreWhitespace);
    }

    [Theory]
    [InlineData("xml", "--format must be text or json.")]
    [InlineData("--commits", "Missing value for --format.")]
    public void InvalidFormat_IsRejected(string value, string message) =>
        Assert.Equal(message, Assert.Throws<ArgumentException>(() => CliArgumentParser.Parse(new[] { "--format", value, "file.cs" })).Message);
    [Theory]
    [InlineData("--author", "Missing value for --author.")]
    [InlineData("--sort", "Missing value for --sort.")]
    [InlineData("--format", "Missing value for --format.")]
    [InlineData("--commits", "A file is required.")]
    [InlineData("--", "Expected exactly one file after --.")]
    public void MissingArguments_AreRejected(string option, string message) =>
        Assert.Equal(message, Assert.Throws<ArgumentException>(() => CliArgumentParser.Parse(new[] { option })).Message);

    [Theory]
    [InlineData("-h")]
    [InlineData("--help")]
    public void Help_IsRecognized(string flag) => Assert.True(CliArgumentParser.Parse(new[] { flag }).ShowHelp);

    [Fact]
    public void EmptyArguments_ShowHelp() => Assert.True(CliArgumentParser.Parse(Array.Empty<string>()).ShowHelp);

    [Fact]
    public void DuplicateOptions_LastValueWins()
    {
        var options = CliArgumentParser.Parse(new[] { "--sort", "lines", "--sort", "name", "--format", "json", "--format", "text", "--author", "A", "--author", "B", "file.cs" });
        Assert.Equal("name", options.SortBy);
        Assert.Equal(OutputFormat.Text, options.Format);
        Assert.Equal("B", options.AuthorFilter);
    }

    [Fact]
    public void MultipleFiles_AreRejected() => Assert.Throws<ArgumentException>(() => CliArgumentParser.Parse(new[] { "a.cs", "b.cs" }));
}
