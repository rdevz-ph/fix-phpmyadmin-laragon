param()

$ErrorActionPreference = 'Stop'
$configPath = $null

function Write-Step {
    param([string]$Message)
    Write-Host "[*] $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Wait-BeforeExit {
    Write-Host ""
    Read-Host "Press Enter to close"
}

function Write-Utf8NoBom {
    param(
        [string]$Path,
        [string]$Text
    )

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $utf8NoBom)
}

function New-RandomBlowfishSecret {
    $chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()

    return (-join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] }))
}

try {
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Magenta
    Write-Host " phpMyAdmin Blowfish Secret Auto Fix Script " -ForegroundColor Magenta
    Write-Host "============================================" -ForegroundColor Magenta
    Write-Host ""

    Write-Step "Checking common Laragon phpMyAdmin config paths..."

    $paths = @(
        'C:\laragon\etc\apps\phpMyAdmin\config.inc.php',
        'C:\laragon\bin\phpmyadmin\phpMyAdmin\config.inc.php'
    )

    foreach ($path in $paths) {
        Write-Host " - Checking: $path"
        if (Test-Path -LiteralPath $path) {
            $configPath = $path
            break
        }
    }

    if (-not $configPath) {
        throw "Could not find phpMyAdmin config.inc.php in the common Laragon locations."
    }

    Write-Success "Found config file:"
    Write-Host " $configPath"
    Write-Host ""

    Write-Step "Creating backup of config file..."
    $backupPath = "$configPath.bak"
    Copy-Item -LiteralPath $configPath -Destination $backupPath -Force
    Write-Success "Backup created at: $backupPath"
    Write-Host ""

    Write-Step "Generating secure 32-character blowfish_secret..."
    $secret = New-RandomBlowfishSecret
    Write-Success "Secret generated successfully."
    Write-Host " Generated secret: $secret" -ForegroundColor DarkGray
    Write-Host ""

    Write-Step "Reading phpMyAdmin config file..."
    $content = [System.IO.File]::ReadAllText($configPath)
    Write-Success "Config file loaded."
    Write-Host ""

    $patternExists = '\$cfg\[''blowfish_secret''\]\s*='
    $patternSingle = '\$cfg\[''blowfish_secret''\]\s*=\s*''[^'']*'';'
    $patternDouble = '\$cfg\[''blowfish_secret''\]\s*=\s*"[^"]*";'

    if ($content -match $patternExists) {
        Write-Step "Existing blowfish_secret found. Replacing it..."

        $updatedContent = [regex]::Replace(
            $content,
            $patternSingle,
            "`$cfg['blowfish_secret'] = '$secret';",
            1
        )

        if ($updatedContent -eq $content) {
            Write-Warn "Single-quoted format not found. Trying double-quoted format..."
            $updatedContent = [regex]::Replace(
                $content,
                $patternDouble,
                "`$cfg['blowfish_secret'] = '$secret';",
                1
            )
        }

        if ($updatedContent -eq $content) {
            throw "A blowfish_secret line exists, but its format was not recognized."
        }

        $content = $updatedContent
        Write-Success "blowfish_secret replaced."
    }
    else {
        Write-Step "No blowfish_secret line found. Inserting a new one..."

        if ($content -match '<\?php') {
            $content = [regex]::Replace(
                $content,
                '<\?php(\r?\n)?',
                "<?php`r`n`$cfg['blowfish_secret'] = '$secret';`r`n",
                1
            )
            Write-Success "New blowfish_secret inserted."
        }
        else {
            throw "The config file does not appear to be a valid PHP file because '<?php' was not found."
        }
    }

    Write-Host ""
    Write-Step "Saving updated config file as UTF-8 without BOM..."
    Write-Utf8NoBom -Path $configPath -Text $content
    Write-Success "Config file saved successfully."
    Write-Host ""

    Write-Host "============================================" -ForegroundColor Green
    Write-Host " Fix completed successfully." -ForegroundColor Green
    Write-Host " Restart Laragon, then refresh phpMyAdmin." -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green
}
catch {
    Write-Host ""
    Write-Fail "The script failed."
    Write-Fail $_.Exception.Message

    if ($configPath) {
        Write-Host ""
        Write-Host "Detected config path:" -ForegroundColor Yellow
        Write-Host " $configPath"
    }

    Write-Host ""
    Write-Host "Possible reasons:" -ForegroundColor Yellow
    Write-Host " - Laragon is installed in a different folder"
    Write-Host " - phpMyAdmin config file does not exist yet"
    Write-Host " - You do not have permission to modify the file"
    Write-Host " - The config file format is different than expected"
}
finally {
    Wait-BeforeExit
}