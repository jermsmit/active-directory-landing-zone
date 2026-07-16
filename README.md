# Active Directory Landing Zone and Hardening Baseline

An enterprise grade, security first Active Directory (AD) bootstrap template for new deployments. This project automates the creation of a clean Organizational Unit (OU) structure under a `_Production` root, implements a three tier administrative model, deploys departmental role groups using the AGDLP nesting strategy, and provisions the Group Policy Objects (GPOs) needed to restrict lateral movement between tiers.

## Features

- **Isolated Root Architecture:** Configures all active enterprise resources under a single parent `_Production` OU, pinned to the top of the directory tree with the `_` prefix so it sorts above built in containers.
- **Three Tier Administrative Model:** Isolates high privilege credentials (Tier 0) from member servers (Tier 1) and user workstations (Tier 2), and blocks logons that cross tier boundaries.
- **AGDLP Nesting Strategy:** Separates identity roles (Global Groups) from resource permissions (Domain Local Groups) to eliminate privilege creep.
- **Automated GPO Scaffolding:** Creates and links policies that enforce local administrative rights per tier and block downward and lateral logons.
- **Pre-populated Departmental Roles:** Ships with Global Groups for core business units: Sales, Marketing, Engineering, QE, and Customer Support.
- **Accidental Deletion Protection:** All OUs are created with `ProtectedFromAccidentalDeletion`, and the docs cover enabling the AD Recycle Bin as a second layer of protection.

---

## Repository Structure

```text
active-directory-landing-zone/
├── README.md
├── LICENSE
├── scripts/
│   ├── Deploy-ADLandingZone.ps1      <- Builds the OU hierarchy and groups
│   └── Configure-TieredGPOs.ps1      <- Creates and links the tiered admin GPOs
└── docs/
    ├── tiered-administrative-model.md
    ├── agdlp-and-onboarding.md
    ├── enable-ad-recycle-bin.md
    └── images/
        └── tiered-administrative-model.jpg
```

## Architecture Overview

### Organizational Unit (OU) Hierarchy

```text
_Production/
├── 00-Admin/                      <- High privilege administrative accounts
├── 01-Devices/
│   ├── Tier1-Servers/             <- Member servers (File, App, SQL)
│   └── Tier2-Workstations/        <- End-user laptops and desktops
├── 02-Users/
│   ├── Internal/                  <- Standard employee accounts
│   └── External/                  <- Contractors and third-party vendors
├── 03-ServiceAccounts/
│   ├── Tier0-SVC/                 <- High-privilege services (e.g. backups, PKI)
│   ├── Tier1-SVC/                 <- Application service accounts
│   └── Tier2-SVC/                 <- Client-facing / local machine service accounts
└── 04-Groups/
    ├── Role-Groups/                <- Global Groups mapping to job functions
    └── Access-Groups/              <- Domain Local Groups mapping to resource access
```

### Tiered Administrative Model

![Tiered Administrative Model](docs/images/tiered-administrative-model.jpg)

Admin credentials for a given tier are never used to log on to a device in a lower, less trusted tier. See [`docs/tiered-administrative-model.md`](docs/tiered-administrative-model.md) for the full explanation and how the GPOs enforce it.

### AGDLP Group Strategy

Identity (Global Groups) is kept separate from access (Domain Local Groups), so a role change is a single group membership change rather than a scramble to find and revoke stray permissions. See [`docs/agdlp-and-onboarding.md`](docs/agdlp-and-onboarding.md) for the full workflow, including how to onboard a new department.

---

## Prerequisites

- A Windows Server Domain Controller with the **Active Directory PowerShell module** (`RSAT-AD-PowerShell`) available.
- The **Group Policy Management** PowerShell module (`GroupPolicy`) for the GPO script.
- An account with sufficient rights to create OUs, groups, and GPOs (Domain Admin or an equivalently delegated account).
- Run scripts locally on, or via a remote session to, a Domain Controller.

## Usage

Run the scripts in order.

**1. Build the OU hierarchy, admin tier groups, and department role groups:**

```powershell
.\scripts\Deploy-ADLandingZone.ps1
```

This detects your domain automatically, creates the `_Production` OU tree, creates the Tier 0/1/2 Domain Local access groups and the Global role groups, and nests the core admin roles into their matching access groups. It is safe to re-run; existing OUs and groups are detected and skipped.

**2. Create and link the tiered admin GPOs:**

```powershell
.\scripts\Configure-TieredGPOs.ps1
```

This creates `Prod-T1-ServerAdmins-Policy` and `Prod-T2-WorkstationAdmins-Policy` and links them to the `Tier1-Servers` and `Tier2-Workstations` OUs respectively. Note that this script scaffolds the GPOs and links; the actual restricted group and logon rights settings inside each GPO still need to be configured through the Group Policy Management Console (GPMC) or further scripting, since those settings are environment specific.

**3. Enable the AD Recycle Bin (recommended, one time):**

See [`docs/enable-ad-recycle-bin.md`](docs/enable-ad-recycle-bin.md).

## Onboarding New Departments

Once the landing zone is deployed, adding a new team is a two step process: create a Global role group, and nest it into the Domain Local group(s) that grant the access that team needs. Full walkthrough in [`docs/agdlp-and-onboarding.md`](docs/agdlp-and-onboarding.md).

## Disclaimer

These scripts are provided as a starting template. Review and test in a non-production environment before running against a production domain. The GPO script scaffolds policy objects and links only; you are responsible for configuring the actual security settings inside each GPO to match your organization's requirements.

## License

Released under the [MIT License](LICENSE).
