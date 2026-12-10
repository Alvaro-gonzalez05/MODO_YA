<#
.SYNOPSIS
  Genera los iconos y gráficos destacados para las fichas de Google Play.
#>
param(
  [string]$Salida = 'docs/imagenes-play'
)

Add-Type -AssemblyName System.Drawing

$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$destino = Join-Path $raiz $Salida
New-Item -ItemType Directory -Force -Path $destino | Out-Null

function Guardar-Icono($origen, $archivo) {
  $imagen = [System.Drawing.Image]::FromFile((Join-Path $raiz $origen))
  $lienzo = New-Object System.Drawing.Bitmap 512, 512
  $grafico = [System.Drawing.Graphics]::FromImage($lienzo)
  $grafico.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $grafico.Clear([System.Drawing.Color]::Black)
  $grafico.DrawImage($imagen, 0, 0, 512, 512)
  $lienzo.Save((Join-Path $destino $archivo), [System.Drawing.Imaging.ImageFormat]::Png)
  $grafico.Dispose(); $lienzo.Dispose(); $imagen.Dispose()
}

function Guardar-Grafico($logo, $titulo, $subtitulo, $archivo) {
  $imagen = [System.Drawing.Image]::FromFile((Join-Path $raiz $logo))
  $lienzo = New-Object System.Drawing.Bitmap 1024, 500
  $grafico = [System.Drawing.Graphics]::FromImage($lienzo)
  $grafico.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $grafico.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $grafico.Clear([System.Drawing.Color]::FromArgb(12, 12, 12))

  $amarillo = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 214, 0))
  $blanco = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)
  $gris = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(205, 205, 205))
  $fuenteTitulo = New-Object System.Drawing.Font 'Arial', 43, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
  $fuenteSubtitulo = New-Object System.Drawing.Font 'Arial', 23, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)

  # El margen deja al logo entero visible en las vistas recortadas de Play.
  $lado = 355
  $factor = [Math]::Min($lado / $imagen.Width, $lado / $imagen.Height)
  $ancho = [int]($imagen.Width * $factor)
  $alto = [int]($imagen.Height * $factor)
  $grafico.DrawImage($imagen, [int](55 + ($lado - $ancho) / 2), [int]((500 - $alto) / 2), $ancho, $alto)
  $grafico.FillRectangle($amarillo, 472, 170, 62, 7)
  $grafico.DrawString($titulo, $fuenteTitulo, $blanco, 470, 204)
  $grafico.DrawString($subtitulo, $fuenteSubtitulo, $gris, 473, 280)
  $grafico.FillRectangle($amarillo, 0, 483, 1024, 17)

  $lienzo.Save((Join-Path $destino $archivo), [System.Drawing.Imaging.ImageFormat]::Png)
  $fuenteTitulo.Dispose(); $fuenteSubtitulo.Dispose()
  $amarillo.Dispose(); $blanco.Dispose(); $gris.Dispose()
  $grafico.Dispose(); $lienzo.Dispose(); $imagen.Dispose()
}

Guardar-Icono 'apps/modo_ya/assets/icono/icono.png' 'modo-ya-icono-512.png'
Guardar-Icono 'apps/repartidor/assets/icono/icono.png' 'rider-icono-512.png'
Guardar-Grafico 'packages/my_ui/assets/branding/logo_modo_ya.png' "Ped$([char]0xED) en Malarg$([char]0xFC)e" 'Comida y mandados, en una app.' 'modo-ya-destacado-1024x500.png'
Guardar-Grafico 'packages/my_ui/assets/branding/logo_riders.png' "Repart$([char]0xED) con MODO YA" "Env$([char]0xED)os de Malarg$([char]0xFC)e, en tus manos." 'rider-destacado-1024x500.png'

Get-ChildItem -LiteralPath $destino | Select-Object Name, Length
