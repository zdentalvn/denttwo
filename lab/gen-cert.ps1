<#
  Creates lab/lab-key.pem + lab/lab-cert.pem and trusts the cert in LocalMachine\Root.

  Run elevated:  powershell -ExecutionPolicy Bypass -File lab\gen-cert.ps1
  Requires openssl (Git for Windows ships one at C:\Program Files\Git\usr\bin\openssl.exe).

  Why RSA and TLS 1.2 only: the client negotiates TLS 1.2 with AES128-SHA
  (ECDHE-RSA-AES128-SHA), so an ECDSA cert does not work.
#>
$ErrorActionPreference = "Stop"
$lab = Split-Path -Parent $MyInvocation.MyCommand.Path
$key = Join-Path $lab "lab-key.pem"
$crt = Join-Path $lab "lab-cert.pem"

$openssl = (Get-Command openssl -ErrorAction SilentlyContinue).Source
if (-not $openssl) {
  $guess = "C:\Program Files\Git\usr\bin\openssl.exe"
  if (Test-Path $guess) { $openssl = $guess } else { throw "openssl not found - install Git for Windows" }
}

& $openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 `
  -keyout $key -out $crt `
  -subj "/CN=orm.ezdentone.com/O=OneDESIGN lab" `
  -addext "subjectAltName=DNS:orm.ezdentone.com,DNS:s3.ezdentone.com" `
  -addext "extendedKeyUsage=serverAuth"
if ($LASTEXITCODE -ne 0) { throw "openssl failed" }

certutil -addstore Root $crt | Out-Null
Write-Host "cert written: $crt"
Write-Host "key written:  $key"
Write-Host "trusted in LocalMachine\Root"
