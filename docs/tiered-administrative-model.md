# Tiered Administrative Model

The tiered admin model exists to restrict administrative credential exposure across trust boundaries. The core rule: an admin credential for a given tier should never be used to log on to a device in a lower, less trusted tier.

![Tiered Administrative Model](images/tiered-administrative-model.jpg)

- **Tier 0** (Domain Admins): Full control of the forest and domain, including Domain Controllers.
- **Tier 1** (Server Admins): Administrative control of member servers, but not Domain Controllers.
- **Tier 2** (Workstation Admins / Helpdesk): Administrative control of end-user devices only.

## Enforcement via GPO

`scripts/Configure-TieredGPOs.ps1` creates and links two GPOs to enforce this:

**Tier 1: Server Administration Policy** (linked to `Tier1-Servers`)
- Grants `DL-Access-T1-ServerAdmins-Admin` local admin rights on member servers.
- Blocks Tier 2 workstation admins from logging on to servers.

**Tier 2: Workstation Administration Policy** (linked to `Tier2-Workstations`)
- Grants `DL-Access-T2-WorkstationAdmins-Admin` local admin rights on client machines.
- Blocks Tier 0 and Tier 1 admin accounts from logging on to end-user workstations, which prevents credential harvesting via keyloggers or memory scraping on lower-trust devices.

This is the same principle illustrated in the diagram above: same-tier logons are allowed, higher-tier admins should not log on to lower-tier resources, and lower-tier admins are blocked from logging on to higher-tier resources.
