param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path,
    [string]$Container = 'mysql-dev',
    [string]$Docker = "$env:LOCALAPPDATA\Programs\DockerDesktop\resources\bin\docker.exe"
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Docker)) {
    $Docker = 'docker'
}

$envPath = Join-Path $RepoRoot '.env'
if (Test-Path -LiteralPath $envPath) {
    throw "ABORT: $envPath already exists. Refusing to overwrite local credentials."
}

$rootShell = 'export MYSQL_PWD=$(cat $MYSQL_ROOT_PASSWORD_FILE); exec mysql -uroot -N -B'

function Invoke-RootSql([string]$sql) {
    $out = $sql | & $Docker exec -i $Container sh -c $rootShell 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "SQL failed: $out"
    }
    return $out
}

$existing = Invoke-RootSql "SELECT SCHEMA_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME IN ('amall_dev','amall_test'); SELECT user FROM mysql.user WHERE user IN ('amall_dev_user','amall_test_user');"
$existingLines = @($existing | Where-Object { $_.Trim() -ne '' })
if ($existingLines.Count -gt 0) {
    throw "ABORT: target database or user already exists: $($existingLines -join ', ')"
}

function New-RandomPassword {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'
    $bytes = New-Object byte[] 28
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return (-join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] }))
}

$devPw = New-RandomPassword
$testPw = New-RandomPassword

$sql = @"
CREATE DATABASE amall_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE amall_test CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE USER 'amall_dev_user'@'%' IDENTIFIED BY '$devPw';
GRANT ALL PRIVILEGES ON amall_dev.* TO 'amall_dev_user'@'%';
CREATE USER 'amall_test_user'@'%' IDENTIFIED BY '$testPw';
GRANT ALL PRIVILEGES ON amall_test.* TO 'amall_test_user'@'%';
FLUSH PRIVILEGES;
"@
$null = Invoke-RootSql $sql
Write-Output 'DATABASES_AND_USERS_CREATED=YES'

$verify = Invoke-RootSql "SELECT SCHEMA_NAME, DEFAULT_CHARACTER_SET_NAME, DEFAULT_COLLATION_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME IN ('amall_dev','amall_test') ORDER BY SCHEMA_NAME; SELECT user, host FROM mysql.user WHERE user IN ('amall_dev_user','amall_test_user') ORDER BY user;"
$verify | Where-Object { $_.Trim() -ne '' } | ForEach-Object { Write-Output $_ }

$urlSuffix = '?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai&sslMode=DISABLED&allowPublicKeyRetrieval=true'
$envContent = @"
# Local environment values. Ignored by .gitignore; never commit or print.
SERVER_PORT=8080
AMALL_DEV_DB_URL=jdbc:mysql://127.0.0.1:3307/amall_dev$urlSuffix
AMALL_DEV_DB_USERNAME=amall_dev_user
AMALL_DEV_DB_PASSWORD=$devPw
AMALL_TEST_DB_URL=jdbc:mysql://127.0.0.1:3307/amall_test$urlSuffix
AMALL_TEST_DB_USERNAME=amall_test_user
AMALL_TEST_DB_PASSWORD=$testPw
"@
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($envPath, $envContent, $utf8NoBom)
Write-Output 'ENV_FILE_WRITTEN=YES'
