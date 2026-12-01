# CP-154 (T-110, #91): escaneo de puertos de churoviaje-server DESDE AFUERA (la laptop, no el servidor).
# Se espera que respondan solo el 22, el 80 (que redirige) y el 443.
#
# Uso, en PowerShell:   .\escanear-puertos.ps1 [-Dominio churoviaje.orelqu.com]
#
# Con Nmap instalado (https://nmap.org/download, el instalador de Windows) revisa los 65 535 puertos TCP.
# Sin Nmap, prueba uno por uno los puertos que usa o podría usar el proyecto.
# La salida tapa las direcciones IP, así se puede pegar como evidencia.
param([string]$Dominio = 'churoviaje.orelqu.com')

function Tapar([string]$texto) {
  $texto = $texto -replace '\b\d{1,3}(\.\d{1,3}){3}\b', '<IP>'
  return $texto -replace '\b[0-9a-fA-F]{1,4}(:{1,2}[0-9a-fA-F]{0,4}){2,7}', '<IP>'
}

"Escaneo de puertos de $Dominio desde afuera · $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$nmap = Get-Command nmap -ErrorAction SilentlyContinue
if ($nmap) {
  "Con Nmap, los 65 535 puertos TCP (tarda unos minutos):"
  $salida = & nmap -Pn -p- -T4 --open $Dominio 2>&1 | Out-String
  Tapar $salida
  $abiertos = [regex]::Matches($salida, '(?m)^(\d+)/tcp\s+open') | ForEach-Object { [int]$_.Groups[1].Value }
} else {
  "Sin Nmap: se prueban los puertos del proyecto y los más comunes."
  $puertos = 21, 22, 23, 25, 53, 80, 110, 111, 143, 443, 3000, 3306, 5000, 5432, 5433, 6379, 8000, 8080, 8081, 8090, 8091, 8443, 9000, 9090
  $abiertos = @()
  foreach ($p in $puertos) {
    $c = New-Object System.Net.Sockets.TcpClient
    $intento = $c.BeginConnect($Dominio, $p, $null, $null)
    $responde = $intento.AsyncWaitHandle.WaitOne(1500) -and $c.Connected
    $c.Close()
    "{0,6}  {1}" -f $p, $(if ($responde) { 'responde' } else { 'no responde' })
    if ($responde) { $abiertos += $p }
  }
}
""
"Responden: $($abiertos -join ', ')"
$redirige = try { (Invoke-WebRequest "http://$Dominio/" -MaximumRedirection 0 -UseBasicParsing -ErrorAction Stop).StatusCode } catch { $_.Exception.Response.StatusCode.value__ }
"El 80 responde $redirige (debe ser 301, la redirección a HTTPS)"
$sobran = $abiertos | Where-Object { $_ -notin 22, 80, 443 }
if ($sobran) { "CP-154 NO pasa: también responden $($sobran -join ', ')" } elseif ($redirige -eq 301) { "CP-154 pasa: solo 22, 80 (redirige) y 443" } else { "CP-154 NO pasa: el 80 no redirige" }
