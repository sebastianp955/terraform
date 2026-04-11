## I created a Virtual Network (VNet) with three separate subnets to keep connections isolated:

**Web Subnet**: Public-facing, allows traffic on ports 80 and 443.
**App Subnet**: Private, only allows traffic from the Web subnet on ports 8080, 5000, and 443.
**DB Subnet**: Secure, only allows traffic from the App subnet for database connections (ports 3306 and 5432).

## Each tier (Web, App, DB) is isolated in its own subnet.

**NSG Rules**: Every subnet has a Network Security Group (NSG) with a "Deny All" rule at the end to block any unauthorized traffic.
**Least Privilege**: Traffic is strictly limited only to the specific ports and sources needed for the app to function.
