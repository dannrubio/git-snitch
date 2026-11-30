using GitSnitch.CommandLine;
using GitSnitch.Formatters;
using GitSnitch.Models;
using GitSnitch.Services;
using Xunit;

namespace GitSnitch.Tests;

public sealed class TextOutputFormatterTests
{
    [Fact]
    public async Task Text_PreservesLegacyLayout()
    {
        var options = new CliOptions { FilePath = "file.cs", IncludeCommits = true };
        var result = BlameAnalysisService.Analyze(new[] { new BlameLine("Alice", 1, "hello", "0123456789") }, options);
        using var writer = new StringWriter();
        await new TextOutputFormatter().WriteAsync(result, options, writer);
        var nl = writer.NewLine;
        Assert.Equal($"Git Snitch: file.cs{nl}\nAuthor: Alice (1 lines){nl}{new string('-', 55)}{nl}    1 | hello [01234567]{nl}", writer.ToString());
    }
    [Fact]
    public async Task Text_CancelledDuringWrite_StopsBeforeNextLine()
    {
        using var source = new CancellationTokenSource();
        using var writer = new CancellingWriter(source);
        var result = new AnalysisResult("sample.cs", new[] { new AuthorGroup("Alice", new[] { new BlameLine("Alice", 1, "hello", "abc") }) });
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => new TextOutputFormatter().WriteAsync(
            result, new CliOptions(), writer, source.Token));
        Assert.Equal(1, writer.Writes);
        Assert.DoesNotContain("hello", writer.ToString());
    }
    private sealed class CancellingWriter(CancellationTokenSource source) : StringWriter
    {
        public int Writes { get; private set; }
        public override Task WriteLineAsync(ReadOnlyMemory<char> buffer, CancellationToken cancellationToken = default)
        {
            Writes++;
            WriteLine(buffer.ToString());
            source.Cancel();
            return Task.CompletedTask;
        }
    }
    [Theory]
    [InlineData(null, "No attributable lines found.")]
    [InlineData("Bob", "No lines found for author: Bob")]
    public async Task EmptyResults_ReportReason(string? filter, string message)
    {
        using var writer = new StringWriter();
        await new TextOutputFormatter().WriteAsync(new AnalysisResult("file.cs", Array.Empty<AuthorGroup>()), new CliOptions { AuthorFilter = filter }, writer);
        Assert.Equal($"Git Snitch: file.cs{writer.NewLine}{message}{writer.NewLine}", writer.ToString());
    }
}
