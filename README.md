# Jellyfin-Contact-Sheet

**Generatore di Contact Sheet (Storyboard) con timestamp per Jellyfin e Kodi.**

![Screenshot](screenshot.png)

## 🎯 Perché questo tool?

Jellyfin e Kodi sono ottimi media server, ma a volte manca un colpo d'occhio visivo sui contenuti. Le "Contact Sheet" (o storyboard) sono griglie di frame estratti da un video, utilissime per:

*   Valutare rapidamente la qualità o il contenuto di un filmato.
*   Creare anteprime personalizzate per la propria libreria multimediale.
*   Documentare la struttura di un video (es. per montaggi o recensioni).

Questo tool automatizza l'estrazione dei frame e la loro composizione in una griglia 4x3 (12 frame), con timestamp sovrapposti per sapere sempre a che punto del video ci si trova.

Fa parte della **[Fabry Toolbox](https://github.com/fabrytoolbox/fabrytoolbox)**, una raccolta di utility PowerShell nate da esigenze concrete.

## ✨ Caratteristiche

*   **Scleta della griglia opportuna da 3x3 fino a 4x4**: frame disposti in una griglia pulita, con proporzioni automatiche (verticale o orizzontale a seconda del video).
*   **Timestamp**: Ogni frame riporta il minuto e il secondo esatti (formato `HH:MM:SS`).
*   **Batch Mode**: Seleziona un'intera cartella e genera un'anteprima per ogni video.
*   **GUI Matrix**: Interfaccia scura, log in tempo reale e barra di avanzamento.
*   **Output Jellyfin-Ready**: Salva il file come `contact_sheet.jpg` nella stessa cartella del video, pronto per essere letto dal media server.

## 🚀 Installazione

Requisiti:
*   **PowerShell 7** o superiore.
*   **FFmpeg** nel PATH di sistema (o configurato in `C:\ffmpeg\bin`).

1.  Scarica il file `Jellyfin-Contact-Sheet.ps1`.
2.  Se PowerShell blocca l'esecuzione:
    ```powershell
    Unblock-File .\Jellyfin-Contact-Sheet.ps1

🕹️ Uso
Avvio rapido (Windows)
Fai doppio clic su avvia.bat. Il launcher verificherà la presenza di PowerShell 7 e FFmpeg, poi avvierà la GUI.

Modalità interattiva
Lancia lo script. Si aprirà la GUI Matrix:

Scegli "Seleziona File Video" per un singolo file.

Scegli "Seleziona Cartella (Batch)" per processare tutti i video in una cartella.

Attendi la generazione. Il file contact_sheet.jpg apparirà nella stessa cartella del video.

🧠 Come funziona
Il cuore dello script si basa su due comandi di FFmpeg:

ffprobe: legge durata, larghezza e altezza del video per calcolare l'intervallo esatto tra i frame.

ffmpeg: usa i filtri fps (per estrarre i frame), scale (per ridimensionarli), drawtext (per i timestamp) e tile (per comporre la griglia). Il parametro nb_frames assicura che la griglia venga riempita completamente.

📋 Roadmap
v1.0 (attuale): Griglia fissa 4x3, timestamp, CLI + GUI Matrix, batch mode.

v1.1: Possibilità di scegliere griglie diverse (es. 5x4 o 3x3) direttamente dalla GUI.

v1.2: Opzione per personalizzare il font e il colore dei timestamp.

🔗 Tool correlati
Fabry Toolbox — La raccolta completa delle utility.

Video-Scene-Splitter — Per estrarre scene da video.

📬 Contatti
Per segnalazioni o idee, apri una Issue in questo repository.
