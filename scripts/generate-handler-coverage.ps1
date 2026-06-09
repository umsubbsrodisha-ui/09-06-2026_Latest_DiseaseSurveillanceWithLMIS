# Generate handler-wise coverage from the latest cobertura XML in TestResults
$cov = Get-ChildItem -Recurse -Filter 'coverage.cobertura.xml' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $cov) { Write-Error 'coverage.cobertura.xml not found under workspace'; exit 1 }
[xml]$xml = Get-Content $cov.FullName -Raw
# Parse numeric attributes using invariant culture
$overallLine = [double]::Parse($xml.coverage.'@line-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
$overallBranch = [double]::Parse($xml.coverage.'@branch-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
Write-Output "Coverage file: $($cov.FullName)"
Write-Output "Overall (all packages) - Lines: $('{0:N2}' -f $overallLine)%  Branches: $('{0:N2}' -f $overallBranch)%"

# Package-level (Surveillance.Application)
$$pkgs = @($xml.coverage.packages.package)
# prefer Surveillance.Application package
$pkg = $pkgs | Where-Object { $_.'@name' -eq 'Surveillance.Application' } | Select-Object -First 1
if (-not $pkg) { $pkg = $pkgs | Select-Object -First 1 }
$pkgLine = [double]::Parse($pkg.'@line-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
$pkgBranch = [double]::Parse($pkg.'@branch-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
Write-Output "Surveillance.Application package - Lines: $('{0:N2}' -f $pkgLine)%  Branches: $('{0:N2}' -f $pkgBranch)%"
Write-Output ""

# Handler wise
$classes = @($pkg.classes.class)
if ($classes.Count -eq 0) { Write-Output "No classes found in package."; exit 0 }
$handlers = @()
foreach ($c in $classes) {
    $name = $c.'@name'
    if ($name -match 'Handler(\b|/)') {
        $lineRate = [double]::Parse($c.'@line-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
        $branchRate = [double]::Parse($c.'@branch-rate', [System.Globalization.CultureInfo]::InvariantCulture) * 100
        $handlers += [PSCustomObject]@{
            Name = $name
            File = $c.'@filename'
            Line = '{0:N2}' -f $lineRate
            Branch = '{0:N2}' -f $branchRate
        }
    }
}
if ($handlers.Count -eq 0) { Write-Output "No handlers found in package."; exit 0 }
Write-Output "Handler-wise coverage (package: Surveillance.Application):"
$handlers | Sort-Object Name | Format-Table @{Label='Handler';Expression={$_.Name}}, @{Label='File';Expression={$_.File}}, @{Label='Lines %';Expression={$_.Line}}, @{Label='Branches %';Expression={$_.Branch}} -AutoSize

# Aggregate across handlers (simple average)
$avgLine = ($handlers | ForEach-Object { [double]$($_.Line) } | Measure-Object -Average).Average
$avgBranch = ($handlers | ForEach-Object { [double]$($_.Branch) } | Measure-Object -Average).Average
Write-Output ""
Write-Output "Handlers average (simple mean) - Lines: $('{0:N2}' -f $avgLine)%  Branches: $('{0:N2}' -f $avgBranch)%"

# exit
exit 0
