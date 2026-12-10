<#
  Completa exclusivamente las dos cuentas zz-revisor creadas para Google Play.
  Les da una muestra de Plus y una carpeta documental ficticia, identificada
  como tal, para que el revisor pueda recorrer las pantallas sin pagar ni
  presentar documentos personales. No toca cuentas de clientes reales.
#>
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$credenciales = Get-Content (Join-Path $raiz 'env\revisor.json') -Raw | ConvertFrom-Json
foreach ($rol in @('cliente', 'repartidor')) {
  $cuenta = $credenciales.$rol
  if (-not $cuenta.usuario_id -or $cuenta.email -notmatch '^zz-revisor-(cliente|repartidor)-\d{14}@modoya\.test$' -or
      $cuenta.email -notmatch "^zz-revisor-$rol-") { throw "Cuenta $rol fuera del alcance de este script" }
}

$proyecto = 'wqahdncdqnzrusrmdyui'
$url = "https://$proyecto.supabase.co"
$token = [Environment]::GetEnvironmentVariable('SUPABASE_TOKEN_MODO_YA', 'User')
if (-not $token) { throw 'Falta SUPABASE_TOKEN_MODO_YA' }
$claves = Invoke-RestMethod -Uri "https://api.supabase.com/v1/projects/$proyecto/api-keys?reveal=true" -Headers @{ Authorization = "Bearer $token" }
$secreta = ($claves | Where-Object { $_.type -eq 'secret' } | Select-Object -First 1).api_key
if (-not $secreta) { throw 'No se obtuvo la clave de servidor' }
$cabeceras = @{ apikey = $secreta; Authorization = "Bearer $secreta" }
$agente = 'modoya-revisor-script/1.0'

$cliente = Invoke-RestMethod -Uri "$url/rest/v1/clientes?select=id&perfil_id=eq.$($credenciales.cliente.usuario_id)" -Headers $cabeceras -UserAgent $agente
$rider = Invoke-RestMethod -Uri "$url/rest/v1/repartidores?select=id,vehiculo,estado_aprobacion&perfil_id=eq.$($credenciales.repartidor.usuario_id)" -Headers $cabeceras -UserAgent $agente
if ($cliente.Count -ne 1 -or $rider.Count -ne 1 -or $rider[0].vehiculo -ne 'moto' -or $rider[0].estado_aprobacion -ne 'aprobado') {
  throw 'Las fichas de prueba no coinciden con lo esperado'
}

# El material dice expresamente que no es una identidad ni un seguro válido.
Add-Type -AssemblyName System.Drawing
function Crear-Muestra([string]$tipo) {
  $imagen = New-Object System.Drawing.Bitmap(800, 500)
  $grafico = [System.Drawing.Graphics]::FromImage($imagen)
  $fondo = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 255, 238))
  $tinta = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(25, 25, 25))
  $titulo = New-Object System.Drawing.Font('Arial', 32, [System.Drawing.FontStyle]::Bold)
  $texto = New-Object System.Drawing.Font('Arial', 20)
  try {
    $grafico.FillRectangle($fondo, 0, 0, 800, 500)
    $grafico.DrawString('DOCUMENTO DE PRUEBA', $titulo, $tinta, 58, 105)
    $grafico.DrawString($tipo, $texto, $tinta, 60, 205)
    $grafico.DrawString('Sin validez legal - solo revisión de Google Play', $texto, $tinta, 60, 300)
    $memoria = New-Object System.IO.MemoryStream
    try { $imagen.Save($memoria, [System.Drawing.Imaging.ImageFormat]::Png); return ,$memoria.ToArray() }
    finally { $memoria.Dispose() }
  } finally {
    $texto.Dispose(); $titulo.Dispose(); $tinta.Dispose(); $fondo.Dispose(); $grafico.Dispose(); $imagen.Dispose()
  }
}

$exigidos = Invoke-RestMethod -Uri "$url/rest/v1/documentos_exigidos?select=tipo&vehiculo=eq.moto&obligatorio=eq.true&order=tipo" -Headers $cabeceras -UserAgent $agente
if ($exigidos.Count -ne 4) { throw "Se esperaban 4 documentos de moto y hay $($exigidos.Count)" }
$riderId = $rider[0].id
foreach ($exigido in $exigidos) {
  $tipo = [string]$exigido.tipo
  $nombre = ($tipo.ToLowerInvariant() -replace '[^a-z0-9]', '-') + '.png'
  $ruta = "$riderId/$nombre"
  $bytes = Crear-Muestra $tipo
  $cabecerasArchivo = $cabeceras.Clone()
  $cabecerasArchivo['x-upsert'] = 'true'
  Invoke-RestMethod -Uri "$url/storage/v1/object/documentos/$ruta" -Method Post -Headers $cabecerasArchivo -UserAgent $agente -ContentType 'image/png' -Body $bytes | Out-Null
  $fila = @{
    repartidor_id = $riderId; tipo = $tipo; archivo_url = $ruta
    estado = 'aprobado'; validado_en = (Get-Date).ToUniversalTime().ToString('o')
    observacion = 'Muestra ficticia de la cuenta de revisión de Google Play; sin validez legal.'
  } | ConvertTo-Json
  $cabecerasFila = $cabeceras.Clone()
  $cabecerasFila['Prefer'] = 'resolution=merge-duplicates,return=representation'
  Invoke-RestMethod -Uri "$url/rest/v1/documentos_repartidor?on_conflict=repartidor_id,tipo" -Method Post -Headers $cabecerasFila -UserAgent $agente -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($fila)) | Out-Null
  Write-Output "Documento de muestra: $tipo"
}

# El beneficio de prueba no se renueva ni genera un pago o cobro.
$plus = Invoke-RestMethod -Uri "$url/rest/v1/suscripciones_plus?select=id,hasta&cliente_id=eq.$($cliente[0].id)&order=hasta.desc&limit=1" -Headers $cabeceras -UserAgent $agente
$hoy = (Get-Date).Date
if ($plus.Count -eq 0 -or [datetime]$plus[0].hasta -le $hoy) {
  $cuerpo = @{ cliente_id = $cliente[0].id; desde = $hoy.ToString('yyyy-MM-dd'); hasta = $hoy.AddDays(30).ToString('yyyy-MM-dd'); precio = 0; renovar = $false } | ConvertTo-Json
  Invoke-RestMethod -Uri "$url/rest/v1/suscripciones_plus" -Method Post -Headers $cabeceras -UserAgent $agente -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo)) | Out-Null
  Write-Output 'Plus de prueba habilitado por 30 días; sin pago ni renovación'
} else { Write-Output 'Plus de prueba ya activo' }
