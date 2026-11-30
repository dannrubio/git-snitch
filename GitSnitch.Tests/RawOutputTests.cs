using System.Diagnostics;
using System.Text;
using System.Text.Json;
using Xunit;

namespace GitSnitch.Tests;

public sealed class RawOutputTests
{
    [Theory]
    [InlineData("text")]
    [InlineData("json")]
    public async Task Cli_OutputIsStrictUtf8WithoutBom(string format)
    {
        await using var repo = await GitTestRepository.CreateAsync();
        const string code = "// café 日本語 😀";
        await repo.WriteAndCommitAsync("sample.cs", code + "\n", "José");
        var start = new ProcessStartInfo("dotnet")
        {
            WorkingDirectory = repo.Root, UseShellExecute = false,
            RedirectStandardOutput = true, RedirectStandardError = true,
            CreateNoWindow = true
        };
        foreach (var arg in new[] { typeof(GitBlameService).Assembly.Location, "--format", format, "sample.cs" })
            start.ArgumentList.Add(arg);
        using var process = Process.Start(start)!;
        using var deadline = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        using var bytes = new MemoryStream();
        var stdout = process.StandardOutput.BaseStream.CopyToAsync(bytes, deadline.Token);
        var stderr = process.StandardError.ReadToEndAsync(deadline.Token);
        try
        {
            await Task.WhenAll(stdout, stderr, process.WaitForExitAsync(deadline.Token));
            Assert.Equal(0, process.ExitCode);
            Assert.Empty(await stderr);
            var raw = bytes.ToArray();
            Assert.False(raw.Take(3).SequenceEqual(new byte[] { 0xef, 0xbb, 0xbf }));
            var text = new UTF8Encoding(false, true).GetString(raw);
            if (format == "json")
            {
                using var doc = JsonDocument.Parse(text);
                var group = doc.RootElement.GetProperty("groups")[0];
                Assert.Equal("José", group.GetProperty("author").GetString());
                Assert.Equal(code, group.GetProperty("lines")[0].GetProperty("code").GetString());
            }
            else
            {
                Assert.Contains("José", text);
                Assert.Contains(code, text);
            }
        }
        finally
        {
            if (!process.HasExited) process.Kill(entireProcessTree: true);
            await process.WaitForExitAsync().WaitAsync(TimeSpan.FromSeconds(5));
        }
    }
}
