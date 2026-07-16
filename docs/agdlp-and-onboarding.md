# AGDLP Group Strategy and Onboarding New Teams

This project uses the **AGDLP** nesting strategy (Account, Global, Domain Local, Permission) to keep identity separate from access. In practice, that means:

- **Global Groups** (`G-Role-*`) represent *who someone is*, mapped to a job function or department.
- **Domain Local Groups** (`DL-Access-*`) represent *what can be accessed*, mapped to a specific resource or permission.
- A user is placed only in a Global Group. That Global Group is nested inside one or more Domain Local Groups to grant access.

```text
WHO THEY ARE                                    WHAT THEY ACCESS
┌────────────────────────┐                      ┌────────────────────────────┐
│  Global Role Group      │   Nested Inside ->   │  Domain Local Access Group │
│  G-Role-Engineering      │ ──────────────────> │  DL-Access-EngineeringWiki-Modify │
└────────────────────────┘                      └────────────────────────────┘
```

## Onboarding a New Department or Team

**1. Define the role (Global Group)**

Create one Global Group per job function inside `04-Groups/Role-Groups/`, for example:

- `G-Role-Sales`
- `G-Role-Marketing`
- `G-Role-Engineering`
- `G-Role-QE`
- `G-Role-CustomerSupport`

Users are assigned only to the Global Group that matches their actual job title.

**2. Define the resource (Domain Local Group)**

Create a Domain Local Group inside `04-Groups/Access-Groups/` for each specific resource or permission, for example:

- `DL-Access-SalesPipeline-ReadWrite` (file share or CRM)
- `DL-Access-EngineeringWiki-Modify` (documentation portal)
- `DL-Access-QE-LabServers-RDP` (remote access to test environments)

**3. Connect them (nesting)**

Add the Global Group as a member of the Domain Local Group. For example, to give Engineering access to their wiki, nest `G-Role-Engineering` inside `DL-Access-EngineeringWiki-Modify`.

## Why This Pays Off Later

- **No direct user to resource assignment.** If someone transfers from Engineering to Customer Support, you change their Global Group membership and nothing else. They lose all Engineering access and gain Support access in one move, with no leftover stray permissions.
- **Audit friendly.** When an auditor asks who has write access to the QE lab, you check the membership of `DL-Access-QE-LabServers-RDP` rather than scanning individual accounts.
- **Predictable automation.** Because the naming convention is consistent, future scripts to provision departments or audit membership are simple to write.
