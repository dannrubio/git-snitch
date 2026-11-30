using GitSnitch.CommandLine;
using GitSnitch.Models;

namespace GitSnitch.Services;

public static class BlameAnalysisService
{
    public static AnalysisResult Analyze(IReadOnlyList<BlameLine> lines, CliOptions options,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        var grouped = new Dictionary<string, List<BlameLine>>(StringComparer.OrdinalIgnoreCase);
        foreach (var line in lines)
        {
            cancellationToken.ThrowIfCancellationRequested();
            if (options.AuthorFilter is not null &&
                !line.Author.Contains(options.AuthorFilter, StringComparison.OrdinalIgnoreCase))
                continue;
            if (!grouped.TryGetValue(line.Author, out var group))
                grouped.Add(line.Author, group = new List<BlameLine>());
            group.Add(line);
        }

        var groups = new List<AuthorGroup>(grouped.Count);
        foreach (var (author, group) in grouped)
        {
            cancellationToken.ThrowIfCancellationRequested();
            var orderedLines = group.OrderBy(line => line.LineNumber).ToArray();
            cancellationToken.ThrowIfCancellationRequested();
            groups.Add(new AuthorGroup(author, orderedLines));
        }
        var ordered = options.SortBy == "lines"
            ? groups.OrderByDescending(g => g.LineCount).ThenBy(g => g.Author, StringComparer.OrdinalIgnoreCase)
            : groups.OrderBy(g => g.Author, StringComparer.OrdinalIgnoreCase);
        cancellationToken.ThrowIfCancellationRequested();
        var result = new AnalysisResult(options.FilePath, ordered.ToArray());
        cancellationToken.ThrowIfCancellationRequested();
        return result;
    }
}
