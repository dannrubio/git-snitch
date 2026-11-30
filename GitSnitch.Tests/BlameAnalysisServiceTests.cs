using System.Collections;
using GitSnitch.CommandLine;
using GitSnitch.Models;
using GitSnitch.Services;
using Xunit;

namespace GitSnitch.Tests;

public sealed class BlameAnalysisServiceTests
{
    [Fact]
    public void Analysis_FiltersGroupsAndOrdersLines()
    {
        var result = BlameAnalysisService.Analyze(new BlameLine[]
        {
            new("Alice", 3, "third", "abc"), new("Bob", 2, "second", "def"), new("ALICE", 1, "first", "abc")
        }, new CliOptions { FilePath = "file.cs", AuthorFilter = "ali" });
        var group = Assert.Single(result.Groups);
        Assert.Equal("Alice", group.Author);
        Assert.Equal(new[] { 1, 3 }, group.Lines.Select(x => x.LineNumber));
        Assert.Equal(2, result.TotalLines);
    }
    [Fact]
    public void Analysis_CancelledDuringEnumeration_Throws()
    {
        using var source = new CancellationTokenSource();
        var lines = new CancellingLines(source);
        Assert.Throws<OperationCanceledException>(() =>
            BlameAnalysisService.Analyze(lines, new CliOptions(), source.Token));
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
    [Fact]
    public void EqualCounts_SortByAuthor()
    {
        var result = BlameAnalysisService.Analyze(new[] { new BlameLine("Zoe", 1, "z", "a"), new BlameLine("Alice", 2, "a", "b") }, new CliOptions { SortBy = "lines" });
        Assert.Equal(new[] { "Alice", "Zoe" }, result.Groups.Select(g => g.Author));
    }

    [Fact]
    public void NoMatchingAuthor_ReturnsEmpty()
    {
        var result = BlameAnalysisService.Analyze(new[] { new BlameLine("Alice", 1, "a", "b") }, new CliOptions { AuthorFilter = "Bob" });
        Assert.Empty(result.Groups);
        Assert.Equal(0, result.TotalLines);
        Assert.Equal(0, result.TotalAuthors);
    }

    [Fact]
    public void PreCancelled_Throws()
    {
        Assert.Throws<OperationCanceledException>(() => BlameAnalysisService.Analyze(Array.Empty<BlameLine>(), new CliOptions(), new CancellationToken(true)));
    }
}
