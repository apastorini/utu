# Genera Resultados finales.docx con Word COM
$ErrorActionPreference = 'Stop'
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Add()
$sel = $word.Selection

$sel.Style = $doc.Styles.Item('Título 1')
$sel.TypeText('Taller de Videojuegos 2D 2026 — Resultados finales')
$sel.TypeParagraph()

$sel.Style = $doc.Styles.Item('Normal')
$sel.TypeText('Corrección: 18/11/2026 · Escala 1 a 12')
$sel.TypeParagraph()

$sel.TypeText('Tabla 1 — Nota por integrante')
$sel.TypeParagraph()
$filas = @(
    @('1','Queirolo','Felipe','El Murguista (aventura gráfica)','12'),
    @('2','Ortiz','Joaquín','Chaotic Legacy (defensa con física)','11'),
    @('3','Cabrera','Facundo','Chaotic Legacy (defensa con física)','11'),
    @('3','García','Roibeth','La última válvula (RPG isométrico)','11'),
    @('4','Poblete','Joaquín','La última válvula (RPG isométrico)','11'),
    @('5','Aguerrido','Mauricio','Vida Prestada (RPG isométrico)','11'),
    @('6','Iriarte','Gastón','Wintervania (plataformas y acción)','11'),
    @('7','Cruz','Bruno','Wintervania (plataformas y acción)','11'),
    @('8','Panzera','Daniel','Wintervania (plataformas y acción)','11'),
    @('9','Andrada','Luis','Dead Zone: Uruguay (RPG isométrico)','10'),
    @('10','Arambillety','Macarena','Make a Bridge (físicas)','10'),
    @('11','Correa','Nicolás','Rugido de Megapolis (city builder)','9'),
    @('12','Sparano','Mateo','La Isla Olvidada (aventura gráfica)','8'),
    @('13','Leguisamon','Nahuel','La Isla Olvidada (aventura gráfica)','8'),
    @('14','Hernández','Nicolás','JuegoRPG (RPG táctico)','7'),
    @('15','Clavijo','Diego','Asedio Medieval (físicas)','7'),
    @('16','García','Carlos','MARS & ME (agricultura marciana)','6'),
    @('17','Pibeti','Alan','Varado en Kepler (aventura gráfica)','6')
)

$tbl = $doc.Tables.Add($word.Selection.Range, $filas.Count + 1, 5)
$tbl.Borders.Enable = $true
$encabezado = @('Nº','Apellido','Nombre','Juego','Nota')
for ($c = 0; $c -lt 5; $c++) { $tbl.Cell(1, $c+1).Range.Text = $encabezado[$c] }
$tbl.Rows.Item(1).Range.Font.Bold = $true
for ($f = 0; $f -lt $filas.Count; $f++) {
    $tbl.Cell($f+2, 1).Range.Text = [string]($f+1)
    for ($c = 1; $c -lt 5; $c++) { $tbl.Cell($f+2, $c+1).Range.Text = $filas[$f][$c] }
}
$sel = $word.Selection
$sel.EndKey(6) | Out-Null
$sel.TypeParagraph()
$sel.TypeParagraph()

$sel.TypeText('Tabla 2 — Observaciones sobre nombres (verificados en cada repositorio)')
$sel.TypeParagraph()
$obs = @(
    @('Queirolo, Felipe','El repo solo firma fmq203, pero la cuenta del repo es FQ-DPV2D-2026 (FQ = Felipe Queirolo) y el docente lo confirmó. Coincide.'),
    @('Correa, Nicolás','Corregido por el docente: el nombre correcto es Nicolás Correa (el correo de commits del repo MegapolisUruguay dice bardanca.nicolas@gmail.com y la cuenta es NicolasCB-7472, por lo que la corrección anterior lo dudaba). NOMBRE CONFIRMADO POR EL DOCENTE.'),
    @('Hernández, Nicolás','El repo JuegoRPG solo firma Nicolás (nicolashm28@gmail.com, cuenta HMNico); el apellido viene por lo indicado por el docente. No figura apellido en el repo.'),
    @('García, Carlos','El repo MARS & ME solo firma charliexover (README: Autor: Charliexover); el nombre real viene por lo indicado por el docente. No figura nombre en el repo.'),
    @('Confirmados por el repositorio','Ortiz, Joaquín (joaquinortiz337) · Cabrera, Facundo (doc de diseño + Facu185) · Clavijo, Diego (commits) · Arambillety, Macarena (commits) · Aguerrido, Mauricio (commits) · García, Roibeth y Poblete, Joaquín (commits) · Iriarte, Gastón / Cruz, Bruno / Panzera, Daniel (README + commits) · Andrada, Luis (DISENO.md) · Sparano, Mateo y Leguisamon, Nahuel (README) · Pibeti, Alan (créditos del juego: Hecho por Alan + cuenta alanpibeti2).')
)
$t2 = $doc.Tables.Add($word.Selection.Range, $obs.Count + 1, 2)
$t2.Borders.Enable = $true
$t2.Cell(1,1).Range.Text = 'Integrante'
$t2.Cell(1,2).Range.Text = 'Verificación en el repositorio'
$t2.Rows.Item(1).Range.Font.Bold = $true
for ($f = 0; $f -lt $obs.Count; $f++) {
    $t2.Cell($f+2, 1).Range.Text = $obs[$f][0]
    $t2.Cell($f+2, 2).Range.Text = $obs[$f][1]
}
$sel = $word.Selection
$sel.EndKey(6) | Out-Null
$sel.TypeParagraph()
$sel.TypeParagraph()

$sel.TypeText('Cómo se compuso la nota: verificación práctica de cada repositorio (ejecución del juego, pruebas automáticas cuando las había, duración del video) y cumplimiento de la consigna (menú, Game Over, Victoria, motor del curso, sonido en UI, README de instalación, documento de diseño, lista de assets con licencia, video de 15 a 40 s) más el alcance de mecánicas y el proceso en git. Cada corrección completa está en videojuegos/2026/corrcciones con su archivo .md por grupo.')

$salida = 'C:\Utu\utu\videojuegos\2026\corrcciones\Resultados finales.docx'
$doc.SaveAs([ref]$salida, [ref]16)
$doc.Close($false)
$word.Quit()
Write-Output "OK -> $salida"
