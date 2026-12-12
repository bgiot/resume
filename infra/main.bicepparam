using './main.bicep'

param name = 'swa-resume'
param location = 'eastus2'

// Step 1: leave empty. Step 2 (after the CNAME exists at OVH): set to 'bertrand.giot.be'.
param customDomain = 'bertrand.giot.be'
