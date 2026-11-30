#Requires -Version 7.0
<#
.SYNOPSIS
    Generatore di Contact Sheet (Storyboard) per Jellyfin/Kodi con GUI Matrix.
.DESCRIPTION
    Estrae frame da video e li dispone in una griglia configurabile con timestamp. Supporta file singoli o cartelle (batch).
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ============================================
# FUNZIONI DI LOGICA CORE
# ============================================

function Write-Log {
    param([string]$Message, [string]$Color = "Green", [System.Windows.Forms.RichTextBox]$LogBox = $null)
    $timestamp = Get-Date -Format "HH:mm:ss"
    $logLine = "[$timestamp] $Message"
    
    if ($LogBox) {
        $LogBox.SelectionStart = $LogBox.TextLength
        $LogBox.SelectionLength = 0
        $LogBox.SelectionColor = [System.Drawing.Color]::FromName($Color)
        $LogBox.AppendText("$logLine`n")
        $LogBox.ScrollToCaret()
    }
    Write-Host $logLine -ForegroundColor $Color
}

function Get-VideoInfo {
    param([string]$Path)
    $args = @("-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height:format=duration", "-of", "default=noprint_wrappers=1", $Path)
    $probe = & ffprobe $args 2>&1
    $info = @{ Width = 1920; Height = 1080; Duration = 0 }
    foreach ($line in $probe) {
        if ($line -match "^duration=(.*)") { $info.Duration = [double]$matches[1] }
        if ($line -match "^width=(.*)") { $info.Width = [int]$matches[1] }
        if ($line -match "^height=(.*)") { $info.Height = [int]$matches[1] }
    }
    return $info
}

function New-ContactSheet {
    param(
        [string]$VideoPath,
        [int]$Cols,
        [int]$Rows,
        [bool]$AddTimestamps,
        [System.Windows.Forms.RichTextBox]$LogBox
    )

    $fileName = Split-Path $VideoPath -Leaf
    Write-Log -Message "Analisi: $fileName" -Color "Cyan" -LogBox $LogBox

    $info = Get-VideoInfo -Path $VideoPath
    if ($info.Duration -le 0) {
        Write-Log -Message "ERRORE: Durata non valida per $fileName" -Color "Red" -LogBox $LogBox
        return $false
    }

    $totalFrames = $Cols * $Rows
    $interval = [math]::Floor($info.Duration / $totalFrames)
    if ($interval -lt 1) { $interval = 1 }

    $thumbWidth = 320
    $thumbHeight = [math]::Round($thumbWidth * ($info.Height / $info.Width))
    if ($thumbHeight % 2 -ne 0) { $thumbHeight++ }

    $fps = 1 / $interval
    $filter = "fps=$fps,scale=${thumbWidth}:${thumbHeight}"
    
    if ($AddTimestamps) {
        $filter += ",drawtext=fontfile='C\:/Windows/Fonts/arial.ttf':text='%{pts\:hms}':x=w-tw-10:y=h-th-10:fontsize=16:fontcolor=white:box=1:boxcolor=black@0.6"
    }
    
    $filter += ",tile=${Cols}x${Rows}:nb_frames=${totalFrames}"

    $outputPath = Join-Path (Split-Path $VideoPath -Parent) "contact_sheet.jpg"
    
    $ffmpegArgs = @(
        "-i", $VideoPath,
        "-vf", $filter,
        "-frames:v", "1",
        "-q:v", "2",
        "-y",
        $outputPath
    )

    Write-Log -Message "Generazione griglia ${Cols}x${Rows} per: $fileName" -Color "Yellow" -LogBox $LogBox
    
    $process = Start-Process ffmpeg -ArgumentList $ffmpegArgs -Wait -NoNewWindow -PassThru
    
    if ($process.ExitCode -eq 0 -and (Test-Path $outputPath)) {
        Write-Log -Message "OK: $outputPath" -Color "Green" -LogBox $LogBox
        return $true
    } else {
        Write-Log -Message "ERRORE FFmpeg su: $fileName" -Color "Red" -LogBox $LogBox
        return $false
    }
}

# ============================================
# INTERFACCIA GRAFICA MATRIX
# ============================================

$form = New-Object System.Windows.Forms.Form
$form.Text = "MATRIX CONTACT SHEET GENERATOR"
$form.Size = New-Object System.Drawing.Size(900, 650)
$form.BackColor = [System.Drawing.Color]::Black
$form.ForeColor = [System.Drawing.Color]::Lime
$form.Font = New-Object System.Drawing.Font("Consolas", 10)
$form.StartPosition = "CenterScreen"

# Titolo
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "=== MATRIX CONTACT SHEET ==="
$lblTitle.Font = New-Object System.Drawing.Font("Consolas", 16, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = [System.Drawing.Color]::Lime
$lblTitle.AutoSize = $true
$lblTitle.Location = New-Object System.Drawing.Point(20, 20)
$form.Controls.Add($lblTitle)


# --- PANNELLO OPZIONI (Layout Spaziato) ---
$panelOptions = New-Object System.Windows.Forms.Panel
$panelOptions.Location = New-Object System.Drawing.Point(470, 20) # Spostato un po' a sinistra
$panelOptions.Size = New-Object System.Drawing.Size(390, 110)    # Più largo e alto
$panelOptions.BackColor = [System.Drawing.Color]::Black
$panelOptions.BorderStyle = "FixedSingle"
$form.Controls.Add($panelOptions)

# Etichetta del pannello (Titolo)
$lblOptTitle = New-Object System.Windows.Forms.Label
$lblOptTitle.Text = "OPZIONI GRIGLIA"
$lblOptTitle.Location = New-Object System.Drawing.Point(10, 5)
$lblOptTitle.ForeColor = [System.Drawing.Color]::Lime
$lblOptTitle.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
$lblOptTitle.AutoSize = $true
$panelOptions.Controls.Add($lblOptTitle)

# --- COLONNA SINISTRA: Griglia ---
$lblGrid = New-Object System.Windows.Forms.Label
$lblGrid.Text = "Seleziona formato:"
$lblGrid.Location = New-Object System.Drawing.Point(15, 30)
$lblGrid.AutoSize = $true
$lblGrid.ForeColor = [System.Drawing.Color]::Lime
$panelOptions.Controls.Add($lblGrid)

$lbGrid = New-Object System.Windows.Forms.ListBox
$lbGrid.Location = New-Object System.Drawing.Point(15, 50)
$lbGrid.Size = New-Object System.Drawing.Size(160, 50)
$lbGrid.BackColor = [System.Drawing.Color]::Black
$lbGrid.ForeColor = [System.Drawing.Color]::Lime
$lbGrid.BorderStyle = "FixedSingle"
$lbGrid.Font = New-Object System.Drawing.Font("Consolas", 9)
[void]$lbGrid.Items.Add("4x3 (12 frame)")
[void]$lbGrid.Items.Add("5x3 (15 frame)")
[void]$lbGrid.Items.Add("3x3 (9 frame)")
[void]$lbGrid.Items.Add("4x4 (16 frame)")
$lbGrid.SelectedIndex = 0
$panelOptions.Controls.Add($lbGrid)

# --- COLONNA DESTRA: Opzioni Extra ---
$lblExtra = New-Object System.Windows.Forms.Label
$lblExtra.Text = "Opzioni extra:"
$lblExtra.Location = New-Object System.Drawing.Point(200, 30)
$lblExtra.AutoSize = $true
$lblExtra.ForeColor = [System.Drawing.Color]::Lime
$panelOptions.Controls.Add($lblExtra)

$chkTimestamps = New-Object System.Windows.Forms.CheckBox
$chkTimestamps.Text = "Mostra Timestamp"
$chkTimestamps.Location = New-Object System.Drawing.Point(200, 55)
$chkTimestamps.Checked = $true
$chkTimestamps.AutoSize = $true
$chkTimestamps.ForeColor = [System.Drawing.Color]::Lime
$panelOptions.Controls.Add($chkTimestamps)

# --- PULSANTI INPUT ---
$btnFile = New-Object System.Windows.Forms.Button
$btnFile.Text = "Seleziona File Video"
$btnFile.Location = New-Object System.Drawing.Point(20, 70)
$btnFile.Size = New-Object System.Drawing.Size(200, 40)
$btnFile.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$btnFile.ForeColor = [System.Drawing.Color]::Lime
$btnFile.FlatStyle = "Flat"
$btnFile.FlatAppearance.BorderColor = [System.Drawing.Color]::Lime
$form.Controls.Add($btnFile)

$btnFolder = New-Object System.Windows.Forms.Button
$btnFolder.Text = "Seleziona Cartella (Batch)"
$btnFolder.Location = New-Object System.Drawing.Point(240, 70)
$btnFolder.Size = New-Object System.Drawing.Size(200, 40)
$btnFolder.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$btnFolder.ForeColor = [System.Drawing.Color]::Lime
$btnFolder.FlatStyle = "Flat"
$btnFolder.FlatAppearance.BorderColor = [System.Drawing.Color]::Lime
$form.Controls.Add($btnFolder)

# --- LOG BOX ---
$logBox = New-Object System.Windows.Forms.RichTextBox
$logBox.Location = New-Object System.Drawing.Point(20, 130)
$logBox.Size = New-Object System.Drawing.Size(840, 400)
$logBox.BackColor = [System.Drawing.Color]::FromArgb(10, 10, 10)
$logBox.ForeColor = [System.Drawing.Color]::Lime
$logBox.ReadOnly = $true
$logBox.BorderStyle = "FixedSingle"
$logBox.Font = New-Object System.Drawing.Font("Consolas", 9)
$form.Controls.Add($logBox)

# --- PROGRESS BAR E STATO ---
$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(20, 550)
$progress.Size = New-Object System.Drawing.Size(840, 20)
$progress.Style = "Continuous"
$form.Controls.Add($progress)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "Pronto."
$lblStatus.Location = New-Object System.Drawing.Point(20, 580)
$lblStatus.AutoSize = $true
$lblStatus.ForeColor = [System.Drawing.Color]::Gray
$form.Controls.Add($lblStatus)

# --- FUNZIONI EVENTI ---

# Funzione helper per leggere le opzioni correnti
function Get-SelectedOptions {
    $selectedText = $lbGrid.SelectedItem.ToString()
    
    # Estrae i numeri dalla stringa (es. "4x3 (12 frame)" -> Cols=4, Rows=3)
    if ($selectedText -match "(\d+)x(\d+)") {
        $cols = [int]$matches[1]
        $rows = [int]$matches[2]
    } else {
        $cols = 4; $rows = 3 # Fallback
    }
    
    return @{ Cols = $cols; Rows = $rows; Timestamps = $chkTimestamps.Checked }
}
$btnFile.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Filter = "Video|*.mp4;*.mkv;*.avi;*.mov;*.wmv"
    if ($dialog.ShowDialog() -eq "OK") {
        $logBox.Clear()
        $progress.Value = 0
        $lblStatus.Text = "Elaborazione file singolo..."
        $form.Refresh()
        
        # QUI C'È IL CABLAGGIO FONDAMENTALE:
        $opts = Get-SelectedOptions
        
        # Passiamo i valori dinamici ($opts.Cols, $opts.Rows) alla funzione
        if (New-ContactSheet -VideoPath $dialog.FileName -Cols $opts.Cols -Rows $opts.Rows -AddTimestamps $opts.Timestamps -LogBox $logBox) {
            $lblStatus.Text = "Completato!"
        } else {
            $lblStatus.Text = "Errore."
        }
    }
})

$btnFolder.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($dialog.ShowDialog() -eq "OK") {
        $logBox.Clear()
        $progress.Value = 0
        $videoFiles = @(Get-ChildItem -LiteralPath $dialog.SelectedPath -File | Where-Object { $_.Extension -match '^\.(mp4|mkv|avi|mov|wmv)$' })
        
        if ($videoFiles.Count -eq 0) {
            Write-Log -Message "Nessun video trovato nella cartella." -Color "Yellow" -LogBox $logBox
            return
        }

        Write-Log -Message "Trovati $($videoFiles.Count) video. Avvio batch..." -Color "Cyan" -LogBox $logBox
        $lblStatus.Text = "Batch in corso..."
        $form.Refresh()

        $success = 0
        $fail = 0
        $progress.Maximum = $videoFiles.Count

        for ($i = 0; $i -lt $videoFiles.Count; $i++) {
            $video = $videoFiles[$i]
            $progress.Value = $i + 1
            $lblStatus.Text = "Elaborazione $($i+1) di $($videoFiles.Count)..."
            $form.Refresh()

            # QUI C'È IL CABLAGGIO FONDAMENTALE:
            $opts = Get-SelectedOptions
            
            # Passiamo i valori dinamici alla funzione
            if (New-ContactSheet -VideoPath $video.FullName -Cols $opts.Cols -Rows $opts.Rows -AddTimestamps $opts.Timestamps -LogBox $logBox) {
                $success++
            } else {
                $fail++
            }
        }
        
        Write-Log -Message "BATCH COMPLETATO: $success OK, $fail Falliti." -Color "Magenta" -LogBox $logBox
        $lblStatus.Text = "Batch completato."
    }
})


# Avvio GUI
[void]$form.ShowDialog()