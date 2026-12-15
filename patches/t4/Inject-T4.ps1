$ErrorActionPreference = "Stop"
$nl = [Environment]::NewLine

$sourcePath = "upstream-gps/III.GPS/dllmain.cpp"
$source = Get-Content -Raw -Path $sourcePath

$include = '#include "..\common\injector\injector.hpp"'
if (-not $source.Contains($include)) {
    throw "Could not find the expected injector include; upstream source changed."
}
$define = @'
// TEST BUILD ONLY. This define must never enter the production build.
#define GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
'@
$source = $source.Replace($include, $include + $nl + $nl + $define.Trim())

$logger = @'
#ifdef GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
// Append test evidence beside gta3.exe. This helper never writes to game memory.
static void LogT4TestEvent(const char* message)
{
    char path[MAX_PATH] = { 0 };
    const DWORD length = GetModuleFileNameA(NULL, path, MAX_PATH);
    if (length == 0 || length >= MAX_PATH)
        return;

    char* lastSeparator = NULL;
    for (char* p = path; *p; ++p)
    {
        if (*p == '\\' || *p == '/')
            lastSeparator = p;
    }
    if (!lastSeparator || length + sizeof("gps_ola_t4_test.log") > MAX_PATH)
        return;
    *(lastSeparator + 1) = '\0';
    lstrcatA(path, "gps_ola_t4_test.log");

    HANDLE file = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (file == INVALID_HANDLE_VALUE)
        return;
    DWORD written = 0;
    WriteFile(file, message, lstrlenA(message), &written, NULL);
    CloseHandle(file);
}
#endif
'@

$readPattern = '(?s)(static bool ReadProcessMemorySafe\(.*?return ReadProcessMemory\(GetCurrentProcess\(\), address, output, size, &bytesRead\) != FALSE && bytesRead == size;\r?\n\})\r?\n\r?(static bool IsWritableImageAddress)'
$readRegex = [regex]::new($readPattern)
if (-not $readRegex.IsMatch($source)) {
    throw "Could not locate ReadProcessMemorySafe insertion point."
}
$source = $readRegex.Replace($source, [System.Text.RegularExpressions.MatchEvaluator]{
    param($m)
    return $m.Groups[1].Value + $nl + $nl + $logger + $nl + $nl + $m.Groups[2].Value
}, 1)

$injection = @'
#ifdef GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
    // Inject only when both real anchors agree on an active OLA Paths object.
    // Only this local snapshot is changed; no game/OLA memory is written.
    static bool t4InjectionLogged = false;
    static bool t4FallbackLogged = false;
    if (objectAddress1 != 0 && objectAddress1 == objectAddress2 &&
        objectAddress1 != 0x008F6754)
    {
        if (!t4InjectionLogged)
        {
            char message[160] = { 0 };
            wsprintfA(message, "T4: injected local anchor mismatch; original1=0x%08lX original2=0x%08lX\r\n", objectAddress1, objectAddress2);
            LogT4TestEvent(message);
            t4InjectionLogged = true;
        }
        objectAddress2 ^= 4;
    }
#endif
'@
$anchorPattern = '(?s)(\tif \(!ReadProcessMemorySafe\(reinterpret_cast<const void\*>\(0x41C105\).*?\r?\n\t\treturn NULL;\r?\n)(\r?\n\t// OLA is loaded, but its Paths adjuster did not activate\.)'
$anchorRegex = [regex]::new($anchorPattern)
if (-not $anchorRegex.IsMatch($source)) {
    throw "Could not locate the two-anchor read block."
}
$source = $anchorRegex.Replace($source, [System.Text.RegularExpressions.MatchEvaluator]{
    param($m)
    return $m.Groups[1].Value + $nl + $injection + $m.Groups[2].Value
}, 1)

$guardPattern = 'if \(objectAddress1 != objectAddress2 \|\| objectAddress1 == 0 \|\| objectAddress1 == 0x008F6754\)\r?\n\t\treturn NULL;'
$guardRegex = [regex]::new($guardPattern)
if (-not $guardRegex.IsMatch($source)) {
    throw "Could not locate the mismatch fallback guard."
}
$guardReplacement = @'
if (objectAddress1 != objectAddress2 || objectAddress1 == 0 || objectAddress1 == 0x008F6754)
    {
#ifdef GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
        if (!t4FallbackLogged)
        {
            LogT4TestEvent("T4: mismatch fallback reached; this path-search call was skipped.\r\n");
            t4FallbackLogged = true;
        }
#endif
        return NULL;
    }
'@
$source = $guardRegex.Replace($source, $guardReplacement.TrimEnd(), 1)

if (($source | Select-String -Pattern "GPS_OLA_T4_INJECT_ANCHOR_MISMATCH" -AllMatches).Matches.Count -lt 3) {
    throw "T4 compile-time instrumentation is incomplete."
}
Set-Content -Path $sourcePath -Value $source -NoNewline
Write-Host "T4 local-only mismatch injection and logging inserted."
