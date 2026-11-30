using System.Collections;
using System.Text.Json;
using GitSnitch.CommandLine;
using GitSnitch.Formatters;
using GitSnitch.Models;
using GitSnitch.Services;
using Xunit;

namespace GitSnitch.Tests;

public sealed class EncodingCancellationTests
{
    [Theory]
    [InlineData("text")]
    [InlineData("json")]
    public async Task Cli_PreservesUnicode(string format)
    {
        await using var repo = await GitTestRepository.CreateAsync();
        const string author = "José 山田 Müller";
        const string code = "// 日本語 café 😀";
        await repo.WriteAndCommitAsync("sample.cs", code + "\n", author);
        var result = await GitTestRepository.RunAsync("dotnet", repo.Root,
            typeof(GitBlameService).Assembly.Location, "--format", format, "sample.cs");
        Assert.Equal(0, result.ExitCode);
        Assert.Equal("", result.Stderr);
        if (format == "json")
        {
            using var doc = JsonDocument.Parse(result.Stdout);
            var group = doc.RootElement.GetProperty("groups")[0];
            Assert.Equal(author, group.GetProperty("author").GetString());
            Assert.Equal(code, group.GetProperty("lines")[0].GetProperty("code").GetString());
        }
        else
        {
            Assert.Contains(author, result.Stdout);
            Assert.Contains(code, result.Stdout);
        }
    }

    [Fact]
    public void Analysis_CancelledDuringEnumeration_Throws()
    {
        using var source = new CancellationTokenSource();
        var lines = new CancellingLines(source);
        Assert.Throws<OperationCanceledException>(() =>
            BlameAnalysisService.Analyze(lines, new CliOptions(), source.Token));
    }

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

    [Fact]
    public async Task Json_CancelledDuringGeneration_WritesNothing()
    {
        using var source = new CancellationTokenSource();
        using var writer = new StringWriter();
        var result = new AnalysisResult("sample.cs", new[] { new AuthorGroup("Alice", new CancellingLines(source)) });
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => new JsonOutputFormatter().WriteAsync(
            result, new CliOptions(), writer, source.Token));
        Assert.Empty(writer.ToString());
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

    private sealed class CancellingLines(CancellationTokenSource source) : IReadOnlyList<BlameLine>
    {
        public int Count => 2;
        public BlameLine this[int index] => new("Alice", index + 1, "hello", "abc");
        public IEnumerator<BlameLine> GetEnumerator()
        {
            yield return this[0];
            source.Cancel();
            yield return this[1];
        }
        IEnumerator IEnumerable.GetEnumerator() => GetEnumerator();
    }
}
