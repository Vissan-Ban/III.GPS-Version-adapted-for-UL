$ErrorActionPreference = "Stop"
$nl = [string][char]10
$tab = [string][char]9

$sourcePath = "upstream-gps/III.GPS/dllmain.cpp"
$source = Get-Content -Raw -Path $sourcePath
$source = [regex]::Replace($source, "\r\n?", $nl)

$include = '#include "..\common\injector\injector.hpp"'
if (-not $source.Contains($include)) {
    throw "Could not find the expected injector include; upstream source changed."
}
if ($source.Contains("GPS_OLA_T4_INJECT_ANCHOR_MISMATCH")) {
    throw "T4 injection marker already exists; refusing to inject twice."
}
$define = @'
// TEST BUILD ONLY. This define must never enter the production build.
#define GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
'@
$source = $source.Replace($include, $include + $nl + $nl + $define.Trim())

$loggerMarker = "static bool IsWritableImageAddress"
if (([regex]::Matches($source, [regex]::Escape($loggerMarker))).Count -ne 1) {
    throw "Could not uniquely locate IsWritableImageAddress insertion point."
}
$logger = @'
#ifdef GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
// T4-only evidence logger. Writes beside gta3.exe; never writes to game memory.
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
    if (!lastSeparator)
        return;
    *(lastSeparator + 1) = '\0';
    if (lstrlenA(path) + lstrlenA("gps_ola_t4_test.log") >= MAX_PATH)
        return;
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
$idx = $source.IndexOf($loggerMarker, [StringComparison]::Ordinal)
$source = $source.Insert($idx, $logger)

$anchorMarker = $tab + "// OLA is loaded, but its Paths adjuster did not activate."
if (([regex]::Matches($source, [regex]::Escape($anchorMarker))).Count -ne 1) {
    throw "Could not uniquely locate the OLA Paths state decision."
}
$injection = @'
#ifdef GPS_OLA_T4_INJECT_ANCHOR_MISMATCH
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
$idx = $source.IndexOf($anchorMarker, [StringComparison]::Ordinal)
$lineStart = $source.LastIndexOf($nl, $idx)
if ($lineStart -lt 0) { $lineStart = 0 } else { $lineStart++ }
$source = $source.Insert($lineStart, $injection)

$oldGuard = $tab + "if (objectAddress1 != objectAddress2 || objectAddress1 == 0 || objectAddress1 == 0x008F6754)" + $nl + $tab + $tab + "return NULL;"
if (([regex]::Matches($source, [regex]::Escape($oldGuard))).Count -ne 1) {
    throw "Could not uniquely locate the existing mismatch fallback guard."
}
$newGuard = @'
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
$source = $source.Replace($oldGuard, $newGuard.TrimEnd())

if ([regex]::Matches($source, "GPS_OLA_T4_INJECT_ANCHOR_MISMATCH").Count -lt 4) {
    throw "T4 compile-time instrumentation is incomplete."
}
Set-Content -Path $sourcePath -Value $source -NoNewline -Encoding utf8
Write-Host "T4 local-only mismatch injection and one-shot logging inserted."
