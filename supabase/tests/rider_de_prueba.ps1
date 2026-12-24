<#
  Crea (o borra) un rider de prueba para entrar a MODO YA Rider y revisar sus
  pantallas, sin usar la cuenta de un rider de verdad.

    .\supabase\tests\rider_de_prueba.ps1           # lo crea
    .\supabase\tests\rider_de_prueba.ps1 -Borrar   # lo borra

  Queda aprobado y desconectado. **No conectarlo** con la base real: la app les
  diría a los clientes que hay un rider libre (0081) y le llegarían ofertas de
  pedidos de verdad que nadie va a llevar. Borrarlo al terminar.

  La clave es al azar y va a env/test.json (fuera de git): MY_TEST_RIDER_EMAIL
  y MY_TEST_RIDER_PASSWORD. No se muestra por la consola.

  Va guardado con BOM a propósito, igual que local_de_prueba.ps1: sin él,
  PowerShell 5.1 rompe los acentos.
#>
param([switch]$Borrar)
$ErrorActionPreference = 'Stop'

$repo  = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$ref   = 'wqahdncdqnzrusrmdyui'
$url   = "https://$ref.supabase.co"
$email = 'zz-rider-prueba@modoya.test'
$pat   = [Environment]::GetEnvironmentVariable('SUPABASE_TOKEN_MODO_YA', 'User')
if (-not $pat) { throw 'Falta la variable de entorno SUPABASE_TOKEN_MODO_YA' }
$mh   = @{ Authorization = "Bearer $pat" }
$keys = Invoke-RestMethod -Uri "https://api.supabase.com/v1/projects/$ref/api-keys?reveal=true" -Headers $mh
$sec  = ($keys | Where-Object { $_.type -eq 'secret' } | Select-Object -First 1).api_key
$h    = @{ apikey = $sec; Authorization = "Bearer $sec" }
$ua   = 'modoya-rider-de-prueba/1.0'

function Sql([string]$q) {
  $b = @{ query = $q } | ConvertTo-Json
  Invoke-RestMethod -Uri "https://api.supabase.com/v1/projects/$ref/database/query" -Method Post -Headers $mh `
    -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($b))
}

# Filtrado por id: en PowerShell 5.1 una respuesta vacía ([]) cuenta como un
# elemento y parecía que la cuenta ya existía.
$existente = @(Sql "select id from auth.users where email = '$email'" | Where-Object { $_.id })
$testJson  = Join-Path $repo 'env\test.json'

if ($Borrar) {
  if (-not $existente.Count) { 'No hay rider de prueba.'; return }
  # El usuario se lleva en cascada su perfil y su ficha de rider.
  Invoke-RestMethod -Uri "$url/auth/v1/admin/users/$($existente[0].id)" -Method Delete -Headers $h -UserAgent $ua | Out-Null
  'Rider de prueba borrado.'
  return
}
if ($existente.Count) { throw "Ya existe $email. Para empezar de cero: -Borrar y volver a crear." }

$clave = "Prueba-$([guid]::NewGuid().ToString('N').Substring(0, 14))"
$cuerpo = @{
  email = $email; password = $clave; email_confirm = $true
  # El trigger alta_usuario solo le cree a app_metadata (migración 0017).
  app_metadata = @{ rol = 'repartidor' }
  user_metadata = @{ nombre = 'Rider de prueba'; telefono = '2604000000' }
} | ConvertTo-Json -Depth 4
$u = Invoke-RestMethod -Uri "$url/auth/v1/admin/users" -Method Post -Headers $h -UserAgent $ua `
  -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo))

try {
  Sql @"
insert into repartidores (perfil_id, ciudad_id, nombre, telefono, vehiculo, estado_aprobacion, aprobado_en)
values ('$($u.id)', (select id from ciudades where activa order by creado_en limit 1),
        'Rider de prueba', '2604000000', 'moto', 'aprobado', now());
"@ | Out-Null
} catch {
  # Sin su ficha, la cuenta no sirve y bloquea el email para el próximo intento.
  Invoke-RestMethod -Uri "$url/auth/v1/admin/users/$($u.id)" -Method Delete -Headers $h -UserAgent $ua | Out-Null
  throw
}

$salida = [ordered]@{}
if (Test-Path $testJson) {
  $test = Get-Content $testJson -Raw | ConvertFrom-Json
  foreach ($p in $test.PSObject.Properties) { $salida[$p.Name] = $p.Value }
}
$salida['MY_TEST_RIDER_EMAIL'] = $email
$salida['MY_TEST_RIDER_PASSWORD'] = $clave
[System.IO.File]::WriteAllText($testJson, ($salida | ConvertTo-Json), (New-Object System.Text.UTF8Encoding $false))

"Rider de prueba creado: $email"
'La clave quedó en env\test.json (MY_TEST_RIDER_PASSWORD).'
