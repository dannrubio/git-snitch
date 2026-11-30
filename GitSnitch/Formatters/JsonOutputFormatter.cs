using System.Buffers;
using System.Text;
using System.Text.Json;
using GitSnitch.CommandLine;
using GitSnitch.Models;

namespace GitSnitch.Formatters;

public sealed class JsonOutputFormatter : IOutputFormatter
{
    public async Task WriteAsync(AnalysisResult result, CliOptions options, TextWriter writer,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        var buffer = new ArrayBufferWriter<byte>();
        using (var json = new Utf8JsonWriter(buffer))
        {
            var totalLines = 0;
            foreach (var group in result.Groups)
            {
                cancellationToken.ThrowIfCancellationRequested();
                totalLines = checked(totalLines + group.LineCount);
            }
            json.WriteStartObject();
            json.WriteNumber("schemaVersion", result.SchemaVersion);
            json.WriteString("file", result.File);
            json.WriteNumber("totalLines", totalLines);
            json.WriteNumber("totalAuthors", result.TotalAuthors);
            json.WriteStartArray("groups");
            foreach (var group in result.Groups)
            {
                cancellationToken.ThrowIfCancellationRequested();
                json.WriteStartObject();
                json.WriteString("author", group.Author);
                json.WriteNumber("lineCount", group.LineCount);
                json.WriteStartArray("lines");
                foreach (var line in group.Lines)
                {
                    cancellationToken.ThrowIfCancellationRequested();
                    json.WriteStartObject();
                    json.WriteNumber("lineNumber", line.LineNumber);
                    json.WriteString("code", line.Code);
                    if (options.IncludeCommits && line.Commit is not null)
                        json.WriteString("commit", line.Commit);
                    json.WriteEndObject();
                }
                json.WriteEndArray();
                json.WriteEndObject();
            }
            json.WriteEndArray();
            json.WriteEndObject();
            json.Flush();
        }
        cancellationToken.ThrowIfCancellationRequested();
        var output = Encoding.UTF8.GetString(buffer.WrittenSpan);
        cancellationToken.ThrowIfCancellationRequested();
        await writer.WriteLineAsync(output.AsMemory(), cancellationToken);
        cancellationToken.ThrowIfCancellationRequested();
    }
}
