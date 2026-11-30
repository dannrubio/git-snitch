using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.Json;

// This executable doubles as a controlled Git substitute. It must never
// be installed globally or placed on the caller's permanent PATH.
if (args.Length > 0 && args[0] == "blame")
{
    var ready = Environment.GetEnvironmentVariable("GIT_SNITCH_PROBE_READY")
        ?? throw new InvalidOperationException("Missing probe readiness path.");
    File.WriteAllText(ready + ".tmp", Environment.ProcessId.ToString());
    File.Move(ready + ".tmp", ready);
    await Task.Delay(TimeSpan.FromMinutes(2));
    return 2;
}
if (args.Length != 2 || args[0] != "verify")
{
    Console.Error.WriteLine("Usage: git verify <absolute CLI DLL or executable path>");
    return 2;
}
var root = Path.Combine(Path.GetTempPath(), "git-snitch-signal-" + Guid.NewGuid().ToString("N"));
Directory.CreateDirectory(root);
var readyPath = Path.Combine(root, "ready");
Process? cli = null;
Process? child = null;
ConsoleCancelEventHandler handler = (_, e) => e.Cancel = true;
Console.CancelKeyPress += handler;
try
{
    File.WriteAllText(Path.Combine(root, "sample.cs"), "hello\n");
    var target = Path.GetFullPath(args[1]);
    var isDll = target.EndsWith(".dll", StringComparison.OrdinalIgnoreCase);
    var start = new ProcessStartInfo(isDll ? "dotnet" : target)
    {
        WorkingDirectory = root, UseShellExecute = false,
        RedirectStandardOutput = true, RedirectStandardError = true,
        CreateNoWindow = false
    };
    if (isDll) start.ArgumentList.Add(target);
    start.ArgumentList.Add("sample.cs");
    start.Environment["PATH"] = AppContext.BaseDirectory + Path.PathSeparator + start.Environment["PATH"];
    start.Environment["GIT_SNITCH_PROBE_READY"] = readyPath;
    cli = Process.Start(start) ?? throw new InvalidOperationException("CLI failed to start.");
    var stdout = cli.StandardOutput.ReadToEndAsync();
    var stderr = cli.StandardError.ReadToEndAsync();
    using var deadline = new CancellationTokenSource(TimeSpan.FromSeconds(15));
    while (!File.Exists(readyPath))
    {
        if (cli.HasExited) throw new InvalidOperationException("CLI exited before probe readiness: " + await stderr);
        await Task.Delay(25, deadline.Token);
    }
    child = Process.GetProcessById(int.Parse(File.ReadAllText(readyPath)));
    if (OperatingSystem.IsWindows())
    {
        // Broadcast only inside the dedicated console created by the launcher.
        var members = new uint[16];
        uint memberCount = Native.GetConsoleProcessList(members, (uint)members.Length);
        if (memberCount != 2 || !members.Take(2).Contains((uint)Environment.ProcessId) ||
            !members.Take(2).Contains((uint)cli.Id))
            throw new InvalidOperationException("Console is not isolated to probe and CLI; refusing to broadcast Ctrl+C.");
        if (!Native.GenerateConsoleCtrlEvent(0, 0))
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
    }
    else if (Native.kill(cli.Id, 2) != 0)
        throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
    await cli.WaitForExitAsync(deadline.Token);
    var output = await stdout.WaitAsync(deadline.Token);
    var error = await stderr.WaitAsync(deadline.Token);
    await child.WaitForExitAsync(deadline.Token);
    var checks = new { ExitCodeIsOne = cli.ExitCode == 1,
        CancellationReported = error.Contains("git-snitch: Operation cancelled.", StringComparison.Ordinal) && output.Length == 0,
        GitProcessExited = child.HasExited };
    Console.WriteLine(JsonSerializer.Serialize(checks));
    return checks.ExitCodeIsOne && checks.CancellationReported && checks.GitProcessExited ? 0 : 1;
}
finally
{
    Console.CancelKeyPress -= handler;
    if (cli is not null && !cli.HasExited) cli.Kill(entireProcessTree: true);
    if (child is not null && !child.HasExited) child.Kill(entireProcessTree: true);
    if (cli is not null) await cli.WaitForExitAsync().WaitAsync(TimeSpan.FromSeconds(5));
    if (child is not null) await child.WaitForExitAsync().WaitAsync(TimeSpan.FromSeconds(5));
    cli?.Dispose(); child?.Dispose();
    Directory.Delete(root, true);
}

internal static class Native
{
    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    internal static extern bool GenerateConsoleCtrlEvent(uint ctrlEvent, uint processGroupId);
    [DllImport("kernel32.dll", SetLastError = true)]
    internal static extern uint GetConsoleProcessList([Out] uint[] processList, uint processCount);
    [DllImport("libc", SetLastError = true)]
    internal static extern int kill(int pid, int signal);
}
