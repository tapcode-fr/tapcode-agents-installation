# TAPCODE Agents : installation (ou mise à jour) en une ligne, sur PC (Windows 10 ou 11). À coller dans PowerShell :
#   $env:TCA_CLE='TC-XXXX-XXXX-XXXX-XXXX'; irm <adresse>/install.ps1 | iex
# (la clé de licence est facultative). Rien à installer avant : ce script installe Node.js s'il manque (copie officielle de
# nodejs.org, vérifiée, rangée à part dans %USERPROFILE%\.tapcode-agents-node, sans droits administrateur), télécharge
# TAPCODE Agents, vérifie son empreinte, puis lance l'installation habituelle (pc\installer.ps1).
# Téléchargé ainsi, rien n'est bloqué par Windows (pas d'alerte SmartScreen).
# Claude Code et ChatGPT (Codex) s'installent et se connectent ensuite depuis l'appli, d'un clic.
# Lancé par « irm | iex » dans la fenêtre du client : jamais de « exit » (il fermerait sa fenêtre), tout est dans une
# fonction (variables et réglages restent à l'intérieur), et la clé est retirée de la session à la fin.
# Fichier servi en UTF-8 (raw.githubusercontent.com : « charset=utf-8 »), sans BOM : il n'est jamais lancé par -File.
function Install-TapCodeAgents {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'   # la barre de progression de PowerShell 5.1 rend les téléchargements très lents
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  $url = if ($env:TCA_URL) { $env:TCA_URL.TrimEnd('/') } else { 'https://github.com/tapcode-fr/tapcode-agents-installation/releases/latest/download' }
  $cle = "$env:TCA_CLE"
  $nodeMaj = 22
  function Ok($m) { Write-Host "OK  $m" -ForegroundColor Green }
  function Extraire($zip, $dest) {
    # tar.exe (Windows 10 de 2018 et plus) est bien plus rapide qu'Expand-Archive ; Expand-Archive sinon.
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (Test-Path -LiteralPath $tar) { & $tar -xf $zip -C $dest; if ($LASTEXITCODE -eq 0) { return } }
    Expand-Archive -LiteralPath $zip -DestinationPath $dest -Force
  }
  Write-Host "Installation de TAPCODE Agents`n" -ForegroundColor Cyan
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ('tapcode-' + [guid]::NewGuid())
  try {
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Il faut un Windows 64 bits.' }
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }
    New-Item -ItemType Directory -Path $tmp | Out-Null

    # 1. Node.js 20 ou plus : la copie de TAPCODE si elle est là, sinon celui installé par l'installeur officiel (Program
    #    Files), sinon une copie officielle téléchargée sur nodejs.org et vérifiée avec l'empreinte publiée par nodejs.org.
    $recent = { param($n) try { [int](& $n -p "process.versions.node.split('.')[0]") -ge 20 } catch { $false } }
    $nodeDir = Join-Path $env:USERPROFILE '.tapcode-agents-node'
    $node = Join-Path $nodeDir 'node.exe'
    if (-not ((Test-Path -LiteralPath $node) -and (& $recent $node))) {
      $sys = Join-Path $env:ProgramFiles 'nodejs\node.exe'
      if ((Test-Path -LiteralPath $sys) -and (& $recent $sys)) { $node = $sys }
      else {
        Write-Host '  Téléchargement de Node.js (nodejs.org)…'
        $d = "https://nodejs.org/dist/latest-v$nodeMaj.x"
        try { $sommes = [string](Invoke-RestMethod -UseBasicParsing "$d/SHASUMS256.txt") } catch { throw 'nodejs.org ne répond pas : vérifie ta connexion à Internet, puis recolle la ligne.' }
        $ligne = ($sommes -split "`n") | Where-Object { $_ -match "^[0-9a-f]{64}\s+node-v[0-9.]+-win-$arch\.zip\s*$" } | Select-Object -First 1
        if (-not $ligne) { throw 'Node.js introuvable sur nodejs.org : recolle la ligne dans quelques minutes.' }
        $parts = $ligne.Trim() -split '\s+'
        $f = $parts[1]
        try { Invoke-WebRequest -UseBasicParsing "$d/$f" -OutFile (Join-Path $tmp $f) } catch { throw 'Le téléchargement de Node.js a échoué : vérifie ta connexion, puis recolle la ligne.' }
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $tmp $f)).Hash -ne $parts[0].ToUpper()) { throw 'Node.js téléchargé abîmé (empreinte différente) : recolle la ligne.' }
        # Extrait à côté du dossier final (même disque), puis mis en place d'un coup.
        $partiel = "$nodeDir.partiel"
        if (Test-Path -LiteralPath $partiel) { Remove-Item -LiteralPath $partiel -Recurse -Force }
        Extraire (Join-Path $tmp $f) $partiel
        if (Test-Path -LiteralPath $nodeDir) { Remove-Item -LiteralPath $nodeDir -Recurse -Force }
        Move-Item -LiteralPath (Join-Path $partiel ($f -replace '\.zip$', '')) -Destination $nodeDir
        Remove-Item -LiteralPath $partiel -Recurse -Force -ErrorAction SilentlyContinue
        if (-not (& $recent $node)) { throw 'Node.js ne démarre pas sur ce PC.' }
      }
    }
    Ok "Node.js $(& $node -v)"

    # 2. TAPCODE Agents : dernière version, vérifiée avec son empreinte.
    Write-Host '  Téléchargement de TAPCODE Agents…'
    $zip = Join-Path $tmp 'tapcode-agents.zip'
    try {
      Invoke-WebRequest -UseBasicParsing "$url/tapcode-agents.zip" -OutFile $zip
      $r = Invoke-WebRequest -UseBasicParsing "$url/tapcode-agents.zip.sha256"
      # Servi comme fichier binaire par GitHub : contenu en octets, relu en texte.
      $somme = $(if ($r.Content -is [byte[]]) { [Text.Encoding]::ASCII.GetString($r.Content) } else { [string]$r.Content }).Trim()
    } catch { throw 'Le téléchargement de TAPCODE Agents a échoué : vérifie ta connexion, puis recolle la ligne.' }
    if (-not $somme -or (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash -ne $somme.ToUpper()) { throw 'TAPCODE Agents téléchargé abîmé (empreinte différente) : recolle la ligne.' }
    Extraire $zip (Join-Path $tmp 'x')
    $installeur = Join-Path $tmp 'x\tapcode-agents\pc\installer.ps1'
    if (-not (Test-Path -LiteralPath $installeur)) { throw 'Le fichier téléchargé est incomplet : recolle la ligne.' }
    Ok 'TAPCODE Agents téléchargé'

    # 3. Installation habituelle (recopie dans %USERPROFILE%\tapcode-agents, données gardées en cas de mise à jour,
    #    raccourcis, démarrage automatique, ouverture de l'appli).
    $env:TCA_NODE = $node; $env:TCA_LICENCE = $cle; $env:TCA_AMORCE = '1'
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $installeur
    if ($LASTEXITCODE -ne 0) { Write-Host "`nL'installation s'est arrêtée (voir le message ci-dessus). Corrige ce qu'il dit, puis recolle la ligne." -ForegroundColor Yellow }
  } catch {
    Write-Host "ERREUR : $($_.Exception.Message)" -ForegroundColor Red
  } finally {
    foreach ($v in 'TCA_NODE', 'TCA_LICENCE', 'TCA_AMORCE', 'TCA_CLE') { Remove-Item -LiteralPath "env:$v" -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  }
}
Install-TapCodeAgents
Remove-Item -LiteralPath function:Install-TapCodeAgents -ErrorAction SilentlyContinue
