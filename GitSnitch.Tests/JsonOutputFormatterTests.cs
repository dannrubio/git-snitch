using System.Collections;
using System.Text.Json;
using GitSnitch.CommandLine;
using GitSnitch.Formatters;
using GitSnitch.Models;
using GitSnitch.Services;
using Xunit;

namespace GitSnitch.Tests;

public sealed class JsonOutputFormatterTests
{
    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task Json_UsesVersionedContractAndOptionalFullCommit(bool commits)
    {
        const string hash = "0123456789012345678901234567890123456789";
        const string code = "\"quoted\" \\ 日本語";
        var options = new CliOptions { FilePath = "file.cs", IncludeCommits = commits };
        var result = BlameAnalysisService.Analyze(new[] { new BlameLine("Alice", 1, code, hash) }, options);
        using var writer = new StringWriter();
        await new JsonOutputFormatter().WriteAsync(result, options, writer);
        using var doc = JsonDocument.Parse(writer.ToString());
        var root = doc.RootElement;
        Assert.Equal(1, root.GetProperty("schemaVersion").GetInt32());
        Assert.Equal(1, root.GetProperty("totalAuthors").GetInt32());
        Assert.Equal(1, root.GetProperty("totalLines").GetInt32());
        var group = root.GetProperty("groups")[0];
        Assert.Equal(1, group.GetProperty("lineCount").GetInt32());
        var line = group.GetProperty("lines")[0];
        Assert.Equal(code, line.GetProperty("code").GetString());
        Assert.Equal(commits, line.TryGetProperty("commit", out var commit));
        if (commits) Assert.Equal(hash, commit.GetString());
    }

    [Fact]
    public async Task Json_EmptyResultsAreValid()
    {
        using var writer = new StringWriter();
        await new JsonOutputFormatter().WriteAsync(new AnalysisResult("file.cs", Array.Empty<AuthorGroup>()), new CliOptions(), writer);
        using var doc = JsonDocument.Parse(writer.ToString());
        Assert.Equal(0, doc.RootElement.GetProperty("groups").GetArrayLength());
        Assert.Equal(0, doc.RootElement.GetProperty("totalLines").GetInt32());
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
    [Fact]
    public async Task CancelledDuringFinalWrite_Throws()
    {
        using var source = new CancellationTokenSource();
        using var writer = new CancellingWriter(source);
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => new JsonOutputFormatter().WriteAsync(new AnalysisResult("file.cs", Array.Empty<AuthorGroup>()), new CliOptions(), writer, source.Token));
        Assert.Equal(1, writer.Writes);
    }

    [Fact]
    public async Task LargeResult_PreservesEveryLine()
    {
        const int count = 10000;
        var lines = Enumerable.Range(1, count).Select(i => new BlameLine("Alice", i, $"line {i}", "abc")).ToArray();
        var result = BlameAnalysisService.Analyze(lines, new CliOptions { FilePath = "large.cs" });
        using var writer = new StringWriter();
        await new JsonOutputFormatter().WriteAsync(result, new CliOptions(), writer);
        using var doc = JsonDocument.Parse(writer.ToString());
        Assert.Equal(count, doc.RootElement.GetProperty("totalLines").GetInt32());
        var output = doc.RootElement.GetProperty("groups")[0].GetProperty("lines");
        Assert.Equal(count, output.GetArrayLength());
        for (int i = 0; i < count; i++)
        {
            Assert.Equal(i + 1, output[i].GetProperty("lineNumber").GetInt32());
            Assert.Equal(lines[i].Code, output[i].GetProperty("code").GetString());
        }
    }
}
