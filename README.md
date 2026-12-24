# Install LuCi (OpenWrt Web GUI) on a repurposed Wayru Prometheus (COMFAST CF-WA933)
Sourced from guide: https://wiki.nycmesh.net/books/3-hardware-firmware/page/comfast-cf-wa933-wayru-wifi-6-access-point
***I am not affiliated with the NYC mesh project and they aren't at fault if this breaks your router***


These scripts will install LuCi (GUI interface for OpenWRT) to a connected AP (AFTER re-flashing the firmware according to the guide) and then prompt for a New Root  for the router.

There are 4 modes this can run in, 
- 1: Automatic: (Use bundled APKs if present, otherwise it will try to download packages directly to the Router)
- 2: Offline: Transfer the APKs present in /apks folder to the Router, then try the install
- 3: Online: Download and Install Packages FROM an internet-connected Router (WAN port connected to Modem)
- 4: Fetch Fresh Bundle and Deploy: Run the provided script to download the required APKs to your machine, then transfer and install on the Router in Offline mode.
  
  
## Windows: 
Double-click `deploy.cmd` and follow prompts
Or run in Non-Interactive Mode with `.\windows\deploy.cmd -Router 192.168.1.1 -Mode offline` 
## Linux: 
run ```sh linux/deploy.sh``` via terminal and follow prompts 
Or run in Non-Interactive Mode with `sh linux/deploy.sh 192.168.1.1 offline`
### Default Settings:
Router is assumed to be at 192.168.1.1
