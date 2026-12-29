$ErrorActionPreference = "Stop"

function Run-Step {
    param(
        [string]$Title,
        [scriptblock]$Action
    )

    Write-Host "`n==> $Title" -ForegroundColor Cyan
    & $Action
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FALHOU: $Title (exit code $LASTEXITCODE)" -ForegroundColor Red
        exit $LASTEXITCODE
    }
    Write-Host "OK: $Title" -ForegroundColor Green
}

Run-Step "Formatação" {
    mix format --check-formatted
}

Run-Step "Compilação estrita (sem warnings)" {
    mix compile --warnings-as-errors
}

Run-Step "Testes automatizados" {
    mix test
}

Run-Step "Dependências não utilizadas" {
    mix deps.unlock --check-unused
}

Run-Step "Auditoria Hex (CVEs)" {
    mix hex.audit
}

Run-Step "Análise estática de segurança (Sobelow)" {
    if (Test-Path ".sobelow-conf") {
        mix sobelow --config
    } else {
        mix sobelow --exit --skip
    }
}

Write-Host "`n==> Checagens rápidas de código (AST/regex)" -ForegroundColor Cyan

$libFiles = Get-ChildItem -Path "lib" -Recurse -Include "*.ex", "*.exs", "*.heex"

$checks = @(
    @{
        Name    = "Uso de raw/1 em templates/código (risco de XSS)"
        Pattern = '\braw\s*\('
    },
    @{
        Name    = "Possível interpolação SQL insegura"
        Pattern = 'Ecto\.Adapters\.SQL\.query!?\s*\(.*#\{|fragment\s*\(".*#\{'
    },
    @{
        Name    = "Chamadas dinâmicas perigosas (Code.eval / :os.cmd / System.cmd)"
        Pattern = 'Code\.eval_string|:os\.cmd|System\.cmd'
    },
    @{
        Name    = "Possível segredo hardcoded"
        Pattern = '(secret_key_base|api_key|private_key|password)\s*[:=]\s*"[^"]{12,}"'
    }
)

$foundIssues = $false
foreach ($check in $checks) {
    $matches = $libFiles | Select-String -Pattern $check.Pattern
    if ($matches) {
        $foundIssues = $true
        Write-Host "ALERTA: $($check.Name)" -ForegroundColor Yellow
        $matches | ForEach-Object {
            Write-Host "  $($_.Path):$($_.LineNumber): $($_.Line.Trim())" -ForegroundColor DarkYellow
        }
    } else {
        Write-Host "OK: $($check.Name)" -ForegroundColor Green
    }
}

Write-Host "`n==> Revisão de cabeçalhos de segurança / CSP no router.ex" -ForegroundColor Cyan
$router = Get-Content "lib/gestao_carmelo_web/router.ex" -Raw
if ($router -match "put_secure_browser_headers") {
    Write-Host "OK: plug :put_secure_browser_headers presente" -ForegroundColor Green
    if ($router -match "content-security-policy") {
        Write-Host "OK: CSP explícita configurada no router" -ForegroundColor Green
    } else {
        Write-Host "AVISO: put_secure_browser_headers está usando apenas os defaults (sem CSP explícita)." -ForegroundColor Yellow
    }
} else {
    $foundIssues = $true
    Write-Host "FALHA: plug :put_secure_browser_headers não encontrado no router.ex!" -ForegroundColor Red
}

if ($foundIssues) {
    Write-Host "`nPipeline concluído com alertas/revisões pendentes." -ForegroundColor Yellow
    exit 1
}

Write-Host "`nTodas as validações passaram limpas!" -ForegroundColor Green
