using GitSnitch.CommandLine;
using GitSnitch.Formatters;
using GitSnitch.Models;
using Xunit;

namespace GitSnitch.Tests;

public sealed class OutputFormatterCancellationTests
{
    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Formatter_PreCancelled_WritesNothing(bool json)
    {
        using var source = new CancellationTokenSource();
        source.Cancel();
        using var writer = new StringWriter();
        IOutputFormatter formatter = json ? new JsonOutputFormatter() : new TextOutputFormatter();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => formatter.WriteAsync(
            new AnalysisResult("sample.cs", Array.Empty<AuthorGroup>()), new CliOptions(), writer, source.Token));
        Assert.Empty(writer.ToString());
    }
}
