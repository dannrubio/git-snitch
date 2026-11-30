using GitSnitch.CommandLine;
using GitSnitch.Models;

namespace GitSnitch.Formatters;

public sealed class TextOutputFormatter : IOutputFormatter
{
    public async Task WriteAsync(AnalysisResult result, CliOptions options, TextWriter writer,
        CancellationToken cancellationToken = default)
    {
        async Task WriteLineAsync(string value)
        {
            cancellationToken.ThrowIfCancellationRequested();
            await writer.WriteLineAsync(value.AsMemory(), cancellationToken);
            cancellationToken.ThrowIfCancellationRequested();
        }

        cancellationToken.ThrowIfCancellationRequested();
        await WriteLineAsync($"Git Snitch: {result.File}");
        if (result.Groups.Count == 0)
        {
            await WriteLineAsync(options.AuthorFilter is null
                ? "No attributable lines found." : $"No lines found for author: {options.AuthorFilter}");
            return;
        }
        foreach (var group in result.Groups)
        {
            await WriteLineAsync($"\nAuthor: {group.Author} ({group.LineCount} lines)");
            await WriteLineAsync(new string('-', 55));
            foreach (var line in group.Lines)
            {
                var suffix = options.IncludeCommits
                    ? $" [{line.Commit[..Math.Min(8, line.Commit.Length)]}]" : "";
                await WriteLineAsync($"{line.LineNumber,5} | {line.Code}{suffix}");
            }
        }
    }
}
