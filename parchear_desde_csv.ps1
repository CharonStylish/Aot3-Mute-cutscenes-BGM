$inFile  = (Resolve-Path "0x9e309316.file").Path
$csvFile = (Resolve-Path "mapa_81_escenas.csv").Path
$outDir  = Join-Path (Get-Location) "Mod_Listo\asset\fdata\release\data\16"
$outFile = Join-Path $outDir "0x9e309316.file"

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$rows = Import-Csv -Path $csvFile -Delimiter ";"
$targets = @()

foreach ($r in $rows) {
    if (-not [string]::IsNullOrWhiteSpace($r.Archivo_Musica)) {
        $start = [Convert]::ToInt64($r.ByteInicio.Trim(), 16)
        $end   = [Convert]::ToInt64($r.ByteFin.Trim(), 16)
        $targets += [PSCustomObject]@{
            Escena = $r.Escena
            Start  = $start
            End    = $end
            Musica = $r.Archivo_Musica.Trim()
        }
    }
}

if ($targets.Count -eq 0) {
    Write-Host "No hay ninguna cancion escrita en la columna 'Archivo_Musica' del CSV." -ForegroundColor Yellow
    Read-Host "Presiona Enter para salir"
    exit
}

$code = @"
using System;
using System.IO;

public class CsvPatcher {
    public static void Patch(string inPath, string outPath, long[] starts, long[] ends) {
        byte[] data = File.ReadAllBytes(inPath);
        for (int i = 0; i < starts.Length; i++) {
            int zeroStart = (int)starts[i] + 160;
            int zeroEnd   = (int)ends[i];
            if (zeroEnd > zeroStart && zeroEnd < data.Length) {
                Array.Clear(data, zeroStart, zeroEnd - zeroStart + 1);
            }
        }
        File.WriteAllBytes(outPath, data);
    }
}
"@

Add-Type -TypeDefinition $code

$starts = [long[]]($targets | ForEach-Object { $_.Start })
$ends   = [long[]]($targets | ForEach-Object { $_.End })

Write-Host "Silenciando $($targets.Count) escena(s) marcada(s) en el CSV..." -ForegroundColor Cyan
[CsvPatcher]::Patch($inFile, $outFile, $starts, $ends)

foreach ($t in $targets) {
    Write-Host " -> Escena $($t.Escena) silenciada (reservada para: $($t.Musica))" -ForegroundColor Green
}

Write-Host "`nArchivo listo en: $outFile" -ForegroundColor Cyan
Write-Host "Copia la carpeta 'asset' de 'Mod_Listo' dentro de tu carpeta de mod en 'aot3mods\files\'" -ForegroundColor White
Read-Host "`nPresiona Enter para salir"
