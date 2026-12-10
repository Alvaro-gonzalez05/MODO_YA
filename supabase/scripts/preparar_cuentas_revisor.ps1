<#
  Crea cuentas nuevas y reconocibles para que Google Play revise ambas apps.
  No modifica las cuentas existentes. Las claves quedan solo en env/revisor.json.
#>
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$salida = Join-Path $raiz 'env\revisor.json'
if (Test-Path $salida) { throw 'env/revisor.json ya existe; no se crean cuentas duplicadas' }

$proyecto = 'wqahdncdqnzrusrmdyui'
$url = "https://$proyecto.supabase.co"
$token = [Environment]::GetEnvironmentVariable('SUPABASE_TOKEN_MODO_YA', 'User')
if (-not $token) { throw 'Falta SUPABASE_TOKEN_MODO_YA' }
$claves = Invoke-RestMethod -Uri "https://api.supabase.com/v1/projects/$proyecto/api-keys?reveal=true" -Headers @{ Authorization = "Bearer $token" }
$secreta = ($claves | Where-Object { $_.type -eq 'secret' } | Select-Object -First 1).api_key
if (-not $secreta) { throw 'No se obtuvo la clave de servidor' }
$cabeceras = @{ apikey = $secreta; Authorization = "Bearer $secreta" }
$agente = 'modoya-revisor-script/1.0'
$marca = Get-Date -Format 'yyyyMMddHHmmss'

$ciudades = Invoke-RestMethod -Uri "$url/rest/v1/ciudades?select=id&activa=eq.true&order=creado_en.asc&limit=1" -Headers $cabeceras -UserAgent $agente
if (-not $ciudades -or -not $ciudades[0].id) { throw 'No hay ciudad activa' }
$ciudadId = $ciudades[0].id

$cuentas = [ordered]@{}
foreach ($rol in @('cliente', 'repartidor')) {
  $correo = "zz-revisor-$rol-$marca@modoya.test"
  $clave = "Revisor-$([guid]::NewGuid().ToString('N').Substring(0, 20))"
  $nombre = if ($rol -eq 'cliente') { 'Revisor MODO YA' } else { 'Revisor MODO YA Rider' }
  $metadatosApp = if ($rol -eq 'repartidor') { @{ rol = 'repartidor' } } else { @{} }
  $cuerpo = @{
    email = $correo; password = $clave; email_confirm = $true
    app_metadata = $metadatosApp
    user_metadata = @{ nombre = $nombre; telefono = '2604000000' }
  } | ConvertTo-Json -Depth 5
  $usuario = Invoke-RestMethod -Uri "$url/auth/v1/admin/users" -Method Post -Headers $cabeceras -UserAgent $agente -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo))
  if (-not $usuario.id) { throw "No se pudo crear $rol" }

  $cuentas[$rol] = [ordered]@{ email = $correo; password = $clave; usuario_id = $usuario.id }
  [IO.File]::WriteAllText($salida, ($cuentas | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))

  if ($rol -eq 'repartidor') {
    $ficha = @{
      perfil_id = $usuario.id; ciudad_id = $ciudadId; nombre = $nombre
      telefono = '2604000000'; vehiculo = 'moto'
      estado_aprobacion = 'aprobado'; aprobado_en = (Get-Date).ToUniversalTime().ToString('o')
    } | ConvertTo-Json
    Invoke-RestMethod -Uri "$url/rest/v1/repartidores" -Method Post -Headers $cabeceras -UserAgent $agente -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($ficha)) | Out-Null
  }
  Write-Output "Creada cuenta de revision: $rol ($correo)"
}

Write-Output 'Credenciales guardadas en env/revisor.json'
