param(
    [int]$Port = 18424,
    [switch]$Once,
    [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$HtmlPath = Join-Path $ScriptDir "index.html"

# --- 1. Native wlanapi.dll wrapper (C# P/Invoke) ---
$WlanCode = @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public class WlanScanner {
    [DllImport("wlanapi.dll")]
    static extern uint WlanOpenHandle(uint dwClientVersion, IntPtr pReserved, out uint pdwNegotiatedVersion, out IntPtr phClientHandle);

    [DllImport("wlanapi.dll")]
    static extern uint WlanCloseHandle(IntPtr hClientHandle, IntPtr pReserved);

    [DllImport("wlanapi.dll")]
    static extern uint WlanEnumInterfaces(IntPtr hClientHandle, IntPtr pReserved, out IntPtr ppInterfaceList);

    [DllImport("wlanapi.dll")]
    static extern uint WlanScan(IntPtr hClientHandle, ref Guid pInterfaceGuid, IntPtr pDot11Ssid, IntPtr pIeData, IntPtr pReserved);

    [DllImport("wlanapi.dll")]
    static extern uint WlanGetNetworkBssList(IntPtr hClientHandle, ref Guid pInterfaceGuid, IntPtr pDot11Ssid, uint dot11BssType, bool bSecurityEnabled, IntPtr pReserved, out IntPtr ppWlanBssList);

    [DllImport("wlanapi.dll")]
    static extern void WlanFreeMemory(IntPtr pMemory);

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct WLAN_INTERFACE_INFO {
        public Guid InterfaceGuid;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)]
        public string strInterfaceDescription;
        public int isState;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct DOT11_SSID {
        public uint uSSIDLength;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 32)]
        public byte[] ucSSID;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct WLAN_RATE_SET {
        public uint uRateSetLength;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 126)]
        public ushort[] usRateSet;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct WLAN_BSS_ENTRY {
        public DOT11_SSID dot11Ssid;
        public uint uPhyId;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 6)]
        public byte[] dot11Bssid;
        public uint dot11BssType;
        public uint dot11BssPhyType;
        public int lRssi;
        public uint uLinkQuality;
        [MarshalAs(UnmanagedType.U1)]
        public bool bInRegDomain;
        public ushort usBeaconPeriod;
        public ulong ullTimestamp;
        public ulong ullHostTimestamp;
        public ushort usCapabilityInformation;
        public uint ulChCenterFrequency;
        public WLAN_RATE_SET wlanRateSet;
        public uint ulIeOffset;
        public uint ulIeSize;
    }

    public class BssResult {
        public string ssid;
        public string bssid;
        public int rssi;
        public int linkQuality;
        public int channel;
        public int freqMhz;
        public int width;
        public string widthDetail;
        public int? qbss;
        public int? stations;
        public string phy;
        public string band;
    }

    public class ScanOutput {
        public string engine;
        public string iface;
        public string error;
        public int ignored5Ghz;
        public List<BssResult> networks = new List<BssResult>();
    }

    static string PhyName(uint phy) {
        switch (phy) {
            case 4: return "802.11a";
            case 5: return "802.11b";
            case 6: return "802.11g";
            case 7: return "Wi-Fi 4 (n)";
            case 8: return "Wi-Fi 5 (ac)";
            case 10: return "Wi-Fi 6 (ax)";
            case 11: return "Wi-Fi 7 (be)";
            default: return "802.11";
        }
    }

    static int FreqToChannel24(uint freqKhz) {
        int mhz = (int)(freqKhz / 1000);
        if (mhz == 2484) return 14;
        if (mhz >= 2412 && mhz <= 2472) return (mhz - 2407) / 5;
        return 0;
    }

    public static ScanOutput Scan(bool triggerFreshScan) {
        var res = new ScanOutput { engine = "wlanapi.dll", iface = "", error = "" };
        IntPtr handle = IntPtr.Zero;
        uint negVer = 0;
        uint rc = WlanOpenHandle(2, IntPtr.Zero, out negVer, out handle);
        if (rc != 0) {
            if (rc == 5) {
                res.error = "Acceso denegado (codigo 5). En Windows 11 activa 'Servicios de ubicacion' en Configuracion > Privacidad y seguridad > Ubicacion.";
            } else {
                res.error = "WlanOpenHandle fallo (codigo " + rc + "). Verifica que el servicio WLAN AutoConfig este activo.";
            }
            return res;
        }

        try {
            IntPtr pIfList = IntPtr.Zero;
            rc = WlanEnumInterfaces(handle, IntPtr.Zero, out pIfList);
            if (rc != 0 || pIfList == IntPtr.Zero) {
                res.error = "No se pudieron enumerar interfaces Wi-Fi (codigo " + rc + ").";
                return res;
            }

            try {
                int count = Marshal.ReadInt32(pIfList);
                if (count == 0) {
                    res.error = "No se detecto ningun adaptador Wi-Fi activo en este equipo.";
                    return res;
                }

                // Prefer a connected interface (isState == 1), otherwise first ready/non-not_ready interface
                int infoSize = Marshal.SizeOf(typeof(WLAN_INTERFACE_INFO));
                WLAN_INTERFACE_INFO selected = new WLAN_INTERFACE_INFO();
                bool hasSelected = false;
                for (int idx = 0; idx < count; idx++) {
                    IntPtr pItem = new IntPtr(pIfList.ToInt64() + 8 + (long)idx * infoSize);
                    WLAN_INTERFACE_INFO cand = (WLAN_INTERFACE_INFO)Marshal.PtrToStructure(pItem, typeof(WLAN_INTERFACE_INFO));
                    if (!hasSelected) {
                        selected = cand;
                        hasSelected = true;
                    }
                    if (cand.isState == 1) { // wlan_interface_state_connected
                        selected = cand;
                        break;
                    }
                    if (selected.isState == 0 && cand.isState != 0) {
                        selected = cand;
                    }
                }

                res.iface = selected.strInterfaceDescription;
                Guid guid = selected.InterfaceGuid;

                if (triggerFreshScan) {
                    WlanScan(handle, ref guid, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
                    System.Threading.Thread.Sleep(1500);
                }

                IntPtr pBssList = IntPtr.Zero;
                // dot11BssType = 3 (dot11_BSS_type_any)
                rc = WlanGetNetworkBssList(handle, ref guid, IntPtr.Zero, 3, false, IntPtr.Zero, out pBssList);
                if (rc != 0) {
                    if (rc == 5) {
                        res.error = "Acceso denegado (codigo 5). En Windows 11 activa 'Servicios de ubicacion' en Configuracion > Privacidad y seguridad > Ubicacion.";
                    } else {
                        res.error = "WlanGetNetworkBssList fallo (codigo " + rc + ").";
                    }
                    return res;
                }

                try {
                    // WLAN_BSS_LIST: dwTotalSize (4), dwNumberOfItems (4), wlanBssEntries[...]
                    int numItems = Marshal.ReadInt32(pBssList, 4);
                    int entrySize = Marshal.SizeOf(typeof(WLAN_BSS_ENTRY));
                    long baseAddr = pBssList.ToInt64() + 8;

                    for (int i = 0; i < numItems; i++) {
                        IntPtr pEntry = new IntPtr(baseAddr + (long)i * entrySize);
                        WLAN_BSS_ENTRY entry = (WLAN_BSS_ENTRY)Marshal.PtrToStructure(pEntry, typeof(WLAN_BSS_ENTRY));

                        int ch = FreqToChannel24(entry.ulChCenterFrequency);
                        if (ch == 0) {
                            res.ignored5Ghz++;
                            continue;
                        }

                        string ssid = "<Red oculta>";
                        if (entry.dot11Ssid.uSSIDLength > 0 && entry.dot11Ssid.ucSSID != null) {
                            int len = (int)Math.Min(entry.dot11Ssid.uSSIDLength, 32);
                            string raw = Encoding.UTF8.GetString(entry.dot11Ssid.ucSSID, 0, len).Trim('\0');
                            if (!string.IsNullOrWhiteSpace(raw)) ssid = raw;
                        }

                        string bssid = BitConverter.ToString(entry.dot11Bssid).Replace("-", ":");
                        int width = 20;
                        string widthDetail = "20 MHz";
                        int? qbss = null;
                        int? stations = null;

                        // Parse Information Elements (IEs)
                        if (entry.ulIeSize > 0 && entry.ulIeOffset > 0) {
                            byte[] ies = new byte[entry.ulIeSize];
                            IntPtr pIe = new IntPtr(pEntry.ToInt64() + entry.ulIeOffset);
                            Marshal.Copy(pIe, ies, 0, (int)entry.ulIeSize);

                            int pos = 0;
                            while (pos + 2 <= ies.Length) {
                                byte ieId = ies[pos];
                                byte ieLen = ies[pos + 1];
                                if (pos + 2 + ieLen > ies.Length) break;

                                // IE 11 (0x0B): QBSS Load
                                if (ieId == 11 && ieLen == 5) {
                                    stations = ies[pos + 2] | (ies[pos + 3] << 8);
                                    int util = ies[pos + 4];
                                    qbss = (int)Math.Round(util * 100.0 / 255.0);
                                }
                                // IE 61 (0x3D): HT Operation (802.11n channel width)
                                else if (ieId == 61 && ieLen >= 2) {
                                    byte info1 = ies[pos + 3];
                                    int secOffset = info1 & 0x03;
                                    bool staWide = (info1 & 0x04) != 0;
                                    if (staWide && secOffset == 1) {
                                        width = 40;
                                        widthDetail = "40 MHz (+)";
                                    } else if (staWide && secOffset == 3) {
                                        width = 40;
                                        widthDetail = "40 MHz (-)";
                                    }
                                }
                                pos += 2 + ieLen;
                            }
                        }

                        res.networks.Add(new BssResult {
                            ssid = ssid,
                            bssid = bssid,
                            rssi = entry.lRssi,
                            linkQuality = (int)entry.uLinkQuality,
                            channel = ch,
                            freqMhz = (int)(entry.ulChCenterFrequency / 1000),
                            width = width,
                            widthDetail = widthDetail,
                            qbss = qbss,
                            stations = stations,
                            phy = PhyName(entry.dot11BssPhyType),
                            band = "2.4 GHz"
                        });
                    }
                } finally {
                    WlanFreeMemory(pBssList);
                }
            } finally {
                WlanFreeMemory(pIfList);
            }
        } finally {
            WlanCloseHandle(handle, IntPtr.Zero);
        }

        return res;
    }
}
"@

$UseNative = $false
try {
    Add-Type -TypeDefinition $WlanCode -ErrorAction Stop
    $UseNative = $true
} catch {
    $UseNative = $false
}

# --- 2. Fallback scanner using netsh (works in ES/EN Windows) ---
function Invoke-NetshScan {
    $out = @{
        engine      = "netsh (respaldo)"
        iface       = "Wi-Fi"
        error       = ""
        ignored5Ghz = 0
        networks    = @()
    }
    try {
        $lines = & netsh wlan show networks mode=bssid 2>&1
        if ($LASTEXITCODE -ne 0) {
            $out.error = "netsh fallo: " + ($lines -join " ")
            return $out
        }
        $curSsid = ""
        $curNet = $null
        foreach ($line in $lines) {
            $t = $line.Trim()
            if ($t -match '^(?:Nombre de interfaz|Interface name)\s*:\s*(.+)$') {
                $out.iface = $Matches[1].Trim()
            } elseif ($t -match '^SSID\s+\d+\s*:\s*(.*)$') {
                if ($curNet) { $out.networks += $curNet; $curNet = $null }
                $curSsid = $Matches[1].Trim()
                if ([string]::IsNullOrWhiteSpace($curSsid)) { $curSsid = "<Red oculta>" }
            } elseif ($t -match '^BSSID\s+\d+\s*:\s*([0-9a-fA-F:]{17})$') {
                if ($curNet) { $out.networks += $curNet }
                $curNet = [ordered]@{
                    ssid        = $curSsid
                    bssid       = $Matches[1].ToUpper()
                    rssi        = -80
                    linkQuality = 40
                    channel     = 0
                    freqMhz     = 0
                    width       = 20
                    widthDetail = "20 MHz (?)"
                    qbss        = $null
                    stations    = $null
                    phy         = "802.11"
                    band        = "2.4 GHz"
                }
            } elseif ($curNet -and $t -match '^(?:Se.al|Signal)\s*:\s*(\d+)\s*%') {
                $pct = [int]$Matches[1]
                $curNet.linkQuality = $pct
                $curNet.rssi = [int][Math]::Round(($pct / 2.0) - 100)
            } elseif ($curNet -and $t -match '^(?:Canal|Channel)\s*:\s*(\d+)$') {
                $ch = [int]$Matches[1]
                $curNet.channel = $ch
                if ($ch -ge 1 -and $ch -le 13) { $curNet.freqMhz = 2407 + ($ch * 5) }
                elseif ($ch -eq 14) { $curNet.freqMhz = 2484 }
            } elseif ($curNet -and $t -match '^(?:Tipo de radio|Radio type)\s*:\s*(.+)$') {
                $curNet.phy = $Matches[1].Trim()
            }
        }
        if ($curNet) { $out.networks += $curNet }

        $filtered = @()
        foreach ($n in $out.networks) {
            if ($n.channel -ge 1 -and $n.channel -le 14) { $filtered += $n }
            elseif ($n.channel -gt 14) { $out.ignored5Ghz++ }
        }
        $out.networks = $filtered
    } catch {
        $out.error = $_.Exception.Message
    }
    return $out
}

function Get-ScanPayload {
    param([bool]$Fresh = $false)

    $data = $null
    if ($UseNative) {
        $native = [WlanScanner]::Scan($Fresh)
        if ($native.error -and $native.networks.Count -eq 0) {
            $fallback = Invoke-NetshScan
            if (-not $fallback.error -and $fallback.networks.Count -gt 0) {
                $data = $fallback
            } else {
                $data = [ordered]@{
                    engine      = $native.engine
                    iface       = $native.iface
                    error       = $native.error
                    ignored5Ghz = $native.ignored5Ghz
                    networks    = @($native.networks)
                }
            }
        } else {
            $data = [ordered]@{
                engine      = $native.engine
                iface       = $native.iface
                error       = $native.error
                ignored5Ghz = $native.ignored5Ghz
                networks    = @($native.networks)
            }
        }
    } else {
        $data = Invoke-NetshScan
    }

    return [ordered]@{
        timestamp   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        hostname    = $env:COMPUTERNAME
        engine      = $data.engine
        iface       = $data.iface
        error       = $data.error
        ignored5Ghz = $data.ignored5Ghz
        networks    = $data.networks
    }
}

if ($Once) {
    Get-ScanPayload -Fresh $true | ConvertTo-Json -Depth 5
    exit 0
}

# --- 3. Lightweight local HTTP server over TcpListener (zero HTTP.sys / zero admin) ---
$listener = $null
$boundPort = $Port
for ($try = 0; $try -lt 10; $try++) {
    try {
        $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $boundPort)
        $listener.Start()
        break
    } catch {
        $boundPort++
        if ($try -eq 9) { throw "No se pudo abrir puerto local TCP." }
    }
}

function Send-HttpResponse {
    param($Stream, [string]$Status, [string]$ContentType, [byte[]]$Body)
    $header = "HTTP/1.1 $Status`r`nContent-Type: $ContentType`r`nContent-Length: $($Body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
    $hBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
    $Stream.Write($hBytes, 0, $hBytes.Length)
    if ($Body.Length -gt 0) { $Stream.Write($Body, 0, $Body.Length) }
    $Stream.Flush()
}

$url = "http://127.0.0.1:$boundPort/"
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  NetworkWay - Analizador Wi-Fi 2.4 GHz (Debugging)" -ForegroundColor Cyan
Write-Host "  URL local : $url" -ForegroundColor Green
Write-Host "  Motor     : $(if ($UseNative) { 'wlanapi.dll (Nativo)' } else { 'netsh (Respaldo)' })" -ForegroundColor Yellow
Write-Host "  Cierra esta ventana para detener el analizador." -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan

if (-not $NoBrowser) {
    Start-Process $url
}

$running = $true
try {
    while ($running) {
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 3000
            $stream = $client.GetStream()
            $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII)
            $reqLine = $reader.ReadLine()
            if ([string]::IsNullOrEmpty($reqLine)) { continue }
            while ($true) {
                $hdr = $reader.ReadLine()
                if ([string]::IsNullOrEmpty($hdr)) { break }
            }

            $parts = $reqLine.Split(" ")
            $rawUrl = if ($parts.Length -ge 2) { $parts[1] } else { "/" }
            $path = $rawUrl.Split("?")[0]
            $query = if ($rawUrl.Contains("?")) { $rawUrl.Split("?")[1] } else { "" }

            if ($path -eq "/" -or $path -eq "/index.html") {
                $bytes = [System.IO.File]::ReadAllBytes($HtmlPath)
                Send-HttpResponse -Stream $stream -Status "200 OK" -ContentType "text/html; charset=utf-8" -Body $bytes
            } elseif ($path -eq "/api/scan") {
                $fresh = ($query -match "(^|&)fresh=1(&|$)")
                $payload = Get-ScanPayload -Fresh $fresh
                $json = $payload | ConvertTo-Json -Depth 5
                $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
                Send-HttpResponse -Stream $stream -Status "200 OK" -ContentType "application/json; charset=utf-8" -Body $bytes
            } elseif ($path -eq "/api/stop") {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"stopped":true}')
                Send-HttpResponse -Stream $stream -Status "200 OK" -ContentType "application/json; charset=utf-8" -Body $bytes
                $running = $false
            } else {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
                Send-HttpResponse -Stream $stream -Status "404 Not Found" -ContentType "text/plain; charset=utf-8" -Body $bytes
            }
        } catch {
            # Ignore client disconnect
        } finally {
            try { $client.Close() } catch {}
        }
    }
} finally {
    $listener.Stop()
}
