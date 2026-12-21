<#
  Crea (o borra) un local de prueba para entrar a la app como local y revisar
  su panel, sin usar la cuenta de un negocio de verdad.

    .\supabase\tests\local_de_prueba.ps1           # lo crea
    .\supabase\tests\local_de_prueba.ps1 -Borrar   # lo borra, con su menú

  Queda como lo daría de alta la administración: aprobado, en Malargüe y con
  un menú de ejemplo. Sin horarios cargados, así que para los clientes figura
  siempre "Cerrado" y no puede recibir pedidos. Igual aparece en la lista de
  locales de la app publicada mientras exista: borrarlo al terminar.

  La clave es al azar y va a env/test.json (fuera de git): MY_TEST_LOCAL_EMAIL
  y MY_TEST_LOCAL_PASSWORD. No se muestra por la consola.

  Va guardado con BOM a propósito: sin él, PowerShell 5.1 lee el archivo en
  la codificación vieja de Windows y "jamón" llegaba a la base como "jamÃ³n".

  Borra solo esta cuenta. Ojo con preparar_prueba_app.ps1 -Limpiar, que se
  lleva todo lo *@modoya.test, también las cuentas de los revisores de Play.
#>
param([switch]$Borrar)
$ErrorActionPreference = 'Stop'

$repo  = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$ref   = 'wqahdncdqnzrusrmdyui'
$url   = "https://$ref.supabase.co"
$email = 'zz-local-prueba@modoya.test'
$pat   = [Environment]::GetEnvironmentVariable('SUPABASE_TOKEN_MODO_YA', 'User')
if (-not $pat) { throw 'Falta la variable de entorno SUPABASE_TOKEN_MODO_YA' }
$mh   = @{ Authorization = "Bearer $pat" }
$keys = Invoke-RestMethod -Uri "https://api.supabase.com/v1/projects/$ref/api-keys?reveal=true" -Headers $mh
$sec  = ($keys | Where-Object { $_.type -eq 'secret' } | Select-Object -First 1).api_key
$h    = @{ apikey = $sec; Authorization = "Bearer $sec" }
$ua   = 'modoya-local-de-prueba/1.0'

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
  if (-not $existente.Count) { 'No hay local de prueba.'; return }
  # El usuario se lleva en cascada su perfil, el local, el menú y los horarios.
  Invoke-RestMethod -Uri "$url/auth/v1/admin/users/$($existente[0].id)" -Method Delete -Headers $h -UserAgent $ua | Out-Null
  'Local de prueba borrado.'
  return
}
if ($existente.Count) { throw "Ya existe $email. Para empezar de cero: -Borrar y volver a crear." }

$clave = "Prueba-$([guid]::NewGuid().ToString('N').Substring(0, 14))"
$cuerpo = @{
  email = $email; password = $clave; email_confirm = $true
  # El trigger alta_usuario solo le cree a app_metadata (migración 0017).
  app_metadata = @{ rol = 'comercio' }
  user_metadata = @{ nombre = 'Local de prueba'; telefono = '2604000000' }
} | ConvertTo-Json -Depth 4
$u = Invoke-RestMethod -Uri "$url/auth/v1/admin/users" -Method Post -Headers $h -UserAgent $ua `
  -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo))

try {
  Sql @"
do `$`$
declare v_com uuid; v_rub uuid; v_s1 uuid; v_s2 uuid; v_s3 uuid;
begin
  select id into v_rub from rubros where activo and nombre ilike 'pizz%' order by orden limit 1;
  insert into comercios (perfil_id, ciudad_id, nombre, telefono, rubro, rubro_id, calle, ubicacion,
                         estado_aprobacion, aprobado_en, acepta_pedidos)
  values ('$($u.id)', (select id from ciudades where activa order by creado_en limit 1),
          'Local de prueba', '2604000000', coalesce((select nombre from rubros where id = v_rub), 'Pizzería'),
          v_rub, 'Av. San Martín 500', 'SRID=4326;POINT(-69.5853 -35.4700)', 'aprobado', now(), false)
  returning id into v_com;

  insert into secciones_menu (comercio_id, nombre, orden) values (v_com, 'Pizzas', 1) returning id into v_s1;
  insert into secciones_menu (comercio_id, nombre, orden) values (v_com, 'Empanadas', 2) returning id into v_s2;
  insert into secciones_menu (comercio_id, nombre, orden) values (v_com, 'Bebidas', 3) returning id into v_s3;
  insert into productos (comercio_id, seccion_id, nombre, descripcion, precio, orden) values
    (v_com, v_s1, 'Muzzarella grande', 'Salsa de tomate, muzzarella y aceitunas verdes. 8 porciones.', 9800, 1),
    (v_com, v_s1, 'Napolitana', 'Tomate en rodajas, ajo, muzzarella y orégano.', 11200, 2),
    (v_com, v_s1, 'Fugazzeta rellena', 'Doble masa, cebolla caramelizada y muzzarella.', 12400, 3),
    (v_com, v_s2, 'Docena de empanadas de carne', 'Cortada a cuchillo, al horno de barro.', 15000, 1),
    (v_com, v_s2, 'Media docena de jamón y queso', null, 8000, 2),
    (v_com, v_s3, 'Gaseosa 1,5 L', null, 3200, 1);
end `$`$;
"@ | Out-Null
} catch {
  # Sin local, la cuenta no sirve y bloquea el email para el próximo intento.
  Invoke-RestMethod -Uri "$url/auth/v1/admin/users/$($u.id)" -Method Delete -Headers $h -UserAgent $ua | Out-Null
  throw
}

$salida = [ordered]@{}
if (Test-Path $testJson) {
  $test = Get-Content $testJson -Raw | ConvertFrom-Json
  foreach ($p in $test.PSObject.Properties) { $salida[$p.Name] = $p.Value }
}
$salida['MY_TEST_LOCAL_EMAIL'] = $email
$salida['MY_TEST_LOCAL_PASSWORD'] = $clave
[System.IO.File]::WriteAllText($testJson, ($salida | ConvertTo-Json), (New-Object System.Text.UTF8Encoding $false))

"Local de prueba creado: $email"
'La clave quedó en env\test.json (MY_TEST_LOCAL_PASSWORD).'
