# Import Group Policy Module
Import-Module GroupPolicy

# 1. Retrieve Domain Context
$DomainDN = (Get-ADRootDSE).defaultNamingContext
$DomainName = (Get-ADDomain).Forest

Write-Host "Creating and Linking Tiered Admin GPOs for $DomainName..." -ForegroundColor Green

# 2. Define Paths
$ServerOUPath = "OU=Tier1-Servers,OU=01-Devices,OU=_Production,$DomainDN"
$WorkstationOUPath = "OU=Tier2-Workstations,OU=01-Devices,OU=_Production,$DomainDN"

# 3. Create GPO: Tier 1 - Server Admins
$GPO1Name = "Prod-T1-ServerAdmins-Policy"
if (-not (Get-GPO -Name $GPO1Name -ErrorAction SilentlyContinue)) {
    $GPO1 = New-GPO -Name $GPO1Name -Comment "Configures local admin rights on Tier 1 Servers and blocks lower-tier logins."
    New-GPLink -Name $GPO1Name -Target $ServerOUPath -LinkEnabled Yes
    Write-Host "Created and linked GPO: $GPO1Name" -ForegroundColor Cyan
} else {
    Write-Host "GPO '$GPO1Name' already exists." -ForegroundColor Yellow
}

# 4. Create GPO: Tier 2 - Workstation Admins
$GPO2Name = "Prod-T2-WorkstationAdmins-Policy"
if (-not (Get-GPO -Name $GPO2Name -ErrorAction SilentlyContinue)) {
    $GPO2 = New-GPO -Name $GPO2Name -Comment "Configures local admin rights on Tier 2 Workstations and blocks high-tier logins."
    New-GPLink -Name $GPO2Name -Target $WorkstationOUPath -LinkEnabled Yes
    Write-Host "Created and linked GPO: $GPO2Name" -ForegroundColor Cyan
} else {
    Write-Host "GPO '$GPO2Name' already exists." -ForegroundColor Yellow
}

Write-Host "GPO Skeleton layout created successfully!" -ForegroundColor Green