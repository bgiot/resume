// Azure Static Web App (Free) for the resume site.
// Deploy at resource-group scope:
//   az deployment group create -g rg-resume -f infra/main.bicep -p infra/main.bicepparam

@description('Name of the Static Web App (becomes part of the default *.azurestaticapps.net host name).')
param name string = 'swa-resume'

@description('Azure region for the Static Web App control plane. Free tier regions: westeurope, centralus, eastus2, westus2, eastasia.')
@allowed([
  'westeurope'
  'centralus'
  'eastus2'
  'westus2'
  'eastasia'
])
param location string = 'westeurope'

@description('Custom domain to bind (e.g. bertrand.giot.be). Leave empty on the first run; set it once the CNAME record points to the default host name.')
param customDomain string = ''

@description('Tags applied to the resource.')
param tags object = {
  project: 'resume'
}

resource staticSite 'Microsoft.Web/staticSites@2023-12-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {
    // Deployment is done by the GitHub Action with a deployment token,
    // so no repository link is configured here.
    allowConfigFileUpdates: true
    stagingEnvironmentPolicy: 'Enabled'
  }
}

// Subdomain validated via CNAME: the DNS record
//   <customDomain>  CNAME  <defaultHostname>.
// must exist before this resource is deployed.
resource domain 'Microsoft.Web/staticSites/customDomains@2023-12-01' = if (!empty(customDomain)) {
  parent: staticSite
  name: empty(customDomain) ? 'placeholder' : customDomain
  properties: {
    validationMethod: 'cname-delegation'
  }
}

output staticSiteName string = staticSite.name
output defaultHostname string = staticSite.properties.defaultHostname
