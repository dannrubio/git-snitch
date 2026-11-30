using System.Text.Json;
using Xunit;

namespace GitSnitch.Tests;

public sealed class LargeFileIntegrationTests
{
    private const int Count = 10000;
    private const string FileName = "large.cs";
    private static string Code(int n) => $"// unique source line {n:D5}";
    private static string Author(int n) => n <= 5000 ? "Alice" : n <= 8000 ? "Bob" : "Charlie";
    private static async Task<GitTestRepository> CreateFixtureAsync(bool reverseNames = false)
    {
        var repo = await GitTestRepository.CreateAsync();
        try
        {
            foreach (var (count, author) in new[] { (5000, "Alice"), (8000, "Bob"), (Count, "Charlie") })
                await repo.WriteAndCommitAsync(FileName, string.Join('\n', Enumerable.Range(1, count).Select(Code)) + "\n", reverseNames ? (author == "Alice" ? "Charlie" : author == "Charlie" ? "Alice" : author) : author);
            return repo;
        }
        catch { await repo.DisposeAsync(); throw; }
    }
    private static async Task<CommandResult> RunAsync(GitTestRepository repo, params string[] args)
    {
        var result = await GitTestRepository.RunAsync("dotnet", repo.Root,
            new[] { typeof(GitBlameService).Assembly.Location }.Concat(args).Append(FileName).ToArray());
        Assert.Equal(0, result.ExitCode);
        Assert.Empty(result.Stderr);
        return result;
    }
    [Fact]
    public async Task LargeFile_ReadAsync_PreservesAllLines()
    {
        await using var repo = await CreateFixtureAsync();
        var lines = await GitBlameService.ReadAsync(repo.File(FileName), false);
        Assert.Equal(Count, lines.Count);
        var ordered = lines.OrderBy(x => x.LineNumber).ToArray();
        for (int i = 1; i <= Count; i++)
        {
            Assert.Equal(i, ordered[i-1].LineNumber);
            Assert.Equal(Code(i), ordered[i-1].Code);
            Assert.Equal(Author(i), ordered[i-1].Author);
            Assert.Matches("^(?:[0-9a-f]{40}|[0-9a-f]{64})$", ordered[i-1].Commit);
        }
    }
    [Fact]
    public async Task LargeFile_JsonOutput_PreservesAllLines()
    {
        await using var repo = await CreateFixtureAsync();
        var result = await RunAsync(repo, "--format", "json", "--commits");
        using var doc = JsonDocument.Parse(result.Stdout);
        var root = doc.RootElement;
        Assert.Equal(Count, root.GetProperty("totalLines").GetInt32());
        Assert.Equal(3, root.GetProperty("totalAuthors").GetInt32());
        var seen = new HashSet<int>();
        foreach (var group in root.GetProperty("groups").EnumerateArray())
        {
            var author = group.GetProperty("author").GetString();
            var lines = group.GetProperty("lines");
            Assert.Equal(lines.GetArrayLength(), group.GetProperty("lineCount").GetInt32());
            foreach (var line in lines.EnumerateArray())
            {
                int n = line.GetProperty("lineNumber").GetInt32();
                Assert.InRange(n, 1, Count);
                Assert.True(seen.Add(n));
                Assert.Equal(Author(n), author);
                Assert.Equal(Code(n), line.GetProperty("code").GetString());
                Assert.Matches("^(?:[0-9a-f]{40}|[0-9a-f]{64})$", line.GetProperty("commit").GetString()!);
            }
        }
        Assert.Equal(Count, seen.Count);
    }
    [Fact]
    public async Task LargeFile_TextOutput_PreservesAllLines()
    {
        await using var repo = await CreateFixtureAsync();
        var result = await RunAsync(repo);
        var rows = result.Stdout.Split('\n').Select(x => x.TrimEnd('\r')).Where(x => x.Contains(" | ")).ToArray();
        Assert.Equal(Enumerable.Range(1, Count).Select(n => $"{n,5} | {Code(n)}"), rows);
    }
    [Fact]
    public async Task LargeFile_AuthorFilter_ReturnsCorrectLines()
    {
        await using var repo = await CreateFixtureAsync();
        var result = await RunAsync(repo, "--format", "json", "--author", "bob");
        using var doc = JsonDocument.Parse(result.Stdout);
        var root = doc.RootElement;
        Assert.Equal(3000, root.GetProperty("totalLines").GetInt32());
        Assert.Equal(1, root.GetProperty("totalAuthors").GetInt32());
        var group = root.GetProperty("groups")[0];
        Assert.Equal("Bob", group.GetProperty("author").GetString());
        var lines = group.GetProperty("lines");
        Assert.Equal(3000, lines.GetArrayLength());
        for (int i = 0; i < 3000; i++)
        {
            Assert.Equal(5001+i, lines[i].GetProperty("lineNumber").GetInt32());
            Assert.Equal(Code(5001+i), lines[i].GetProperty("code").GetString());
        }
    }
    [Fact]
    public async Task LargeFile_SortByLines_OrdersAuthorsCorrectly()
    {
        await using var repo = await CreateFixtureAsync(reverseNames: true);
        var result = await RunAsync(repo, "--format", "json", "--sort", "lines");
        using var doc = JsonDocument.Parse(result.Stdout);
        var groups = doc.RootElement.GetProperty("groups").EnumerateArray().ToArray();
        Assert.Equal(new[] { "Charlie", "Bob", "Alice" }, groups.Select(g => g.GetProperty("author").GetString()));
        Assert.Equal(new[] { 5000, 3000, 2000 }, groups.Select(g => g.GetProperty("lineCount").GetInt32()));
    }
}
