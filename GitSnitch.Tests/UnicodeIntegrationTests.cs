using System.Text.Json;
using Xunit;

namespace GitSnitch.Tests;

public sealed class UnicodeIntegrationTests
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
    public async Task UnicodePath_IsSupported()
    {
        await using var repo = await GitTestRepository.CreateAsync();
        const string path = "日本語/café file.cs";
        await repo.WriteAndCommitAsync(path, "hello\n");
        var result = await GitTestRepository.RunAsync("dotnet", repo.Root, typeof(GitBlameService).Assembly.Location, "--format", "json", path);
        Assert.Equal(0, result.ExitCode);
        Assert.Empty(result.Stderr);
        using var doc = JsonDocument.Parse(result.Stdout);
        Assert.Equal(path, doc.RootElement.GetProperty("file").GetString());
        Assert.Equal(1, doc.RootElement.GetProperty("totalLines").GetInt32());
    }
}
