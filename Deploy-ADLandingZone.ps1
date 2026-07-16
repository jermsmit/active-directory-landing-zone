# Active Directory Landing Zone Provisioning Script
# Running this will create the OU hierarchy, Admin Tiers, and Department Roles.

Import-Module ActiveDirectory

# 1. Retrieve Domain Context
$DomainDN = (Get-ADRootDSE).defaultNamingContext
Write-Host "Detected Domain DN: $DomainDN" -ForegroundColor Green

# Define the primary top-level landing zone OU
$ParentOUName = "_Production"
$ParentOUPath = "OU=$ParentOUName,$DomainDN"

# 2. Create the Top-Level Parent OU if it doesn't exist
if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ParentOUName'")) {
    Write-Host "Creating Parent OU: $ParentOUName" -ForegroundColor Cyan
    New-ADOrganizationalUnit -Name $ParentOUName -Path $DomainDN -ProtectedFromAccidentalDeletion $true
} else {
    Write-Host "Parent OU '$ParentOUName' already exists." -ForegroundColor Yellow
}

# 3. Define the Child OU Structure
$OUs = @(
    "00-Admin",
    "01-Devices",
    "01-Devices/Tier1-Servers",
    "01-Devices/Tier2-Workstations",
    "02-Users",
    "02-Users/Internal",
    "02-Users/External",
    "03-ServiceAccounts",
    "03-ServiceAccounts/Tier0-SVC",
    "03-ServiceAccounts/Tier1-SVC",
    "03-ServiceAccounts/Tier2-SVC",
    "04-Groups",
    "04-Groups/Role-Groups",
    "04-Groups/Access-Groups"
)

# Create Child OUs
foreach ($OU in $OUs) {
    # Split paths for nested child OUs (e.g. 01-Devices/Tier1-Servers)
    $Parts = $OU -split '/'
    if ($Parts.Count -eq 1) {
        $OUName = $Parts[0]
        $TargetContainer = $ParentOUPath
    } else {
        $OUName = $Parts[1]
        $TargetContainer = "OU=$($Parts[0]),$ParentOUPath"
    }

    $FullOUPath = "OU=$OUName,$TargetContainer"

    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$FullOUPath'")) {
        Write-Host "Creating OU: $OUName under $TargetContainer" -ForegroundColor Cyan
        New-ADOrganizationalUnit -Name $OUName -Path $TargetContainer -ProtectedFromAccidentalDeletion $true
    } else {
        Write-Host "OU '$OUName' already exists at path." -ForegroundColor Yellow
    }
}

# 4. Define Administrative Access Groups (Domain Local - AGDLP Strategy)
# These represent "What permissions are being granted"
$AccessGroupsPath = "OU=Access-Groups,OU=04-Groups,$ParentOUPath"
$AccessGroups = @(
    @{ Name = "DL-Access-T0-DomainControllers-Full"; Description = "Tier 0 - Domain Controller Full Control Access" },
    @{ Name = "DL-Access-T1-ServerAdmins-Admin";     Description = "Tier 1 - Member Server Administrative Access" },
    @{ Name = "DL-Access-T2-WorkstationAdmins-Admin"; Description = "Tier 2 - End-User Device Administrative Access" }
)

Write-Host "`nDeploying Administrative Access Groups..." -ForegroundColor Magenta
foreach ($Group in $AccessGroups) {
    if (-not (Get-ADGroup -Filter "Name -eq '$($Group.Name)'")) {
        New-ADGroup -Name $Group.Name `
                    -GroupScope DomainLocal `
                    -GroupCategory Security `
                    -Path $AccessGroupsPath `
                    -Description $Group.Description `
                    -DisplayName $Group.Name
        Write-Host "Created Access Group: $($Group.Name)" -ForegroundColor Green
    } else {
         Write-Host "Access Group '$($Group.Name)' already exists." -ForegroundColor Yellow
    }
}

# 5. Define Department Role Groups (Global - AGDLP Strategy)
# These represent "Who the users are"
$RoleGroupsPath = "OU=Role-Groups,OU=04-Groups,$ParentOUPath"
$RoleGroups = @(
    # Core Admin Roles
    @{ Name = "G-Role-Tier0-Admins";     Description = "Global Admin Role - Domain Administrators" },
    @{ Name = "G-Role-Tier1-Admins";     Description = "Global Admin Role - Server Administrators" },
    @{ Name = "G-Role-Tier2-Helpdesk";   Description = "Global Admin Role - Desktop & Helpdesk Support Team" },
    # Business Department Roles
    @{ Name = "G-Role-Sales";            Description = "Global Business Role - Sales Department" },
    @{ Name = "G-Role-Marketing";        Description = "Global Business Role - Marketing Department" },
    @{ Name = "G-Role-Engineering";      Description = "Global Business Role - Engineering Department" },
    @{ Name = "G-Role-QE";               Description = "Global Business Role - Quality Engineering Department" },
    @{ Name = "G-Role-CustomerSupport";  Description = "Global Business Role - Customer Support Department" }
)

Write-Host "`nDeploying Department and Admin Role Groups..." -ForegroundColor Magenta
foreach ($Group in $RoleGroups) {
    if (-not (Get-ADGroup -Filter "Name -eq '$($Group.Name)'")) {
        New-ADGroup -Name $Group.Name `
                    -GroupScope Global `
                    -GroupCategory Security `
                    -Path $RoleGroupsPath `
                    -Description $Group.Description `
                    -DisplayName $Group.Name
        Write-Host "Created Role Group: $($Group.Name)" -ForegroundColor Green
    } else {
         Write-Host "Role Group '$($Group.Name)' already exists." -ForegroundColor Yellow
    }
}

# 6. Nesting Roles into Access Groups (The "GDL" step of AGDLP)
Write-Host "`nApplying Nested Group Relationships (Linking Roles to Access Rights)..." -ForegroundColor Magenta

# Helper function to nest a Global Group into a Domain Local Group safely
function Add-GroupNesting {
    param ($ParentGroup, $ChildGroup)
    $Parent = Get-ADGroup -Filter "Name -eq '$ParentGroup'"
    $Child = Get-ADGroup -Filter "Name -eq '$ChildGroup'"
    
    if ($Parent -and $Child) {
        $IsMember = (Get-ADGroupMember -Identity $ParentGroup | Where-Object { $_.SamAccountName -eq $ChildGroup })
        if (-not $IsMember) {
            Add-ADGroupMember -Identity $ParentGroup -Members $ChildGroup
            Write-Host "Successfully nested '$ChildGroup' inside '$ParentGroup'" -ForegroundColor Green
        } else {
            Write-Host "Nesting already exists: '$ChildGroup' is already inside '$ParentGroup'" -ForegroundColor Yellow
        }
    }
}

# Map Admin Roles to their corresponding Tiers
Add-GroupNesting -ParentGroup "DL-Access-T0-DomainControllers-Full" -ChildGroup "G-Role-Tier0-Admins"
Add-GroupNesting -ParentGroup "DL-Access-T1-ServerAdmins-Admin"     -ChildGroup "G-Role-Tier1-Admins"
Add-GroupNesting -ParentGroup "DL-Access-T2-WorkstationAdmins-Admin" -ChildGroup "G-Role-Tier2-Helpdesk"

Write-Host "`nActive Directory Landing Zone successfully provisioned!" -ForegroundColor Green