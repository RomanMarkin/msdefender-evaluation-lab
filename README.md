# MS Defender Evaluation Lab in Azure

This repository contains the Terraform code to provision a fully automated, 
cost-optimized Microsoft Defender for Endpoint (MDE) evaluation lab. 
It deploys a Windows 11 VM (using an ultra-cheap ARM-based compute size), 
configures Azure Automation to handle weekday start/stop schedules, 
and automatically onboards the machine and executes an extensible Python-based threat simulator.

## Prerequisites

### 1. Install Tools
Ensure you have the following installed on your machine:
* [Terraform](https://developer.hashicorp.com/terraform/downloads) (v1.0+)
* [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)

### 2. Authenticate to Azure
You must be logged into your Azure account to allow Terraform to interact with your subscription.

    az login

Once logged in, ensure you are operating in the correct subscription:

    az account list --output table
    az account set --subscription "<YOUR-SUBSCRIPTION-ID>"

### 3. Azure Permissions Requirement
Because this deployment creates an **Azure Automation Account with a Managed Identity** and assigns it the `Virtual Machine Contributor` role, 
your Azure user account must have sufficient privileges to create Role Assignments. 

You need one of the following roles at the Subscription or Resource Group level:
* **Owner**
* **Role Based Access Control Administrator**
* **User Access Administrator**

---

## Step 1: Lab Preparation (One-Time Setup)

Because this lab uses a cost-optimized Windows 11 client image instead of Windows Server, 
Azure cannot automatically inject the MDE onboarding blob. 
You must download your tenant's specific onboarding script and place it in the lab folder before deploying.

### Obtaining the MDE Onboarding Script
1. Log into your Microsoft Defender portal at [security.microsoft.com](https://security.microsoft.com).
2. Navigate to **Settings** > **Endpoints** > **Onboarding**.
3. Select **Windows 10 and 11** as the operating system.
4. Choose **Group Policy** as the deployment method. *(Note: We use the Group Policy version because it executes 100% silently in the background without prompting the user to press 'Y').*
5. Click **Download package** and extract the downloaded `.zip` file.
6. Locate the extracted batch file named `WindowsDefenderATPOnboardingScript.cmd`. Ignore the other `.admx` and `.adml` template files in the zip folder.
7. Move this `.cmd` file directly into your local `lab-scripts/` directory.

*(Note: Terraform will automatically detect this script, upload it securely to Azure, and execute it silently when the VM boots to onboard the device to your portal).*

### Reviewing the Threat Simulator
The `lab-scripts/` directory contains an extensible, modular Python threat simulator. 
* **The Orchestrator:** The `simulator.py` script runs continuously in the background as a Windows Scheduled Task. 
* **The Payloads:** It fires randomized attack modules (e.g., `incident_eicar.py`, `incident_registry.py`) based on a configurable probability matrix defined in the orchestrator.
* **Extensibility:** You can easily add new attack vectors to the lab by creating a new Python file that inherits from the `IncidentGenerator` base class and registering it in the orchestrator's `ATTACK_PROFILE`. 

Terraform will automatically upload your entire simulation suite to an Azure Storage Account and map it to the VM during provisioning.

---

## Step 2: Initialize Terraform

Before running any deployments, you must navigate to the terraform directory and initialize the workspace. This downloads the necessary AzureRM provider plugins.

    cd terraform
    terraform init

---

## Lab Deployment

Before deploying, you must create a local variables file to securely pass the local administrator password and lock down the firewall so only your current network can access the VM.

Create a file named `secrets.tfvars` inside your `terraform/` directory and add the following lines. Replace the password with your own secure password, and the IP address with your current public IP (you can find this by searching "What is my IP" on Google):

    admin_password = "YourSecurePassword123!"
    allowed_rdp_ip = "YOUR.PUBLIC.IP.ADDRESS"

*(Note: Ensure `secrets.tfvars` is added to your `.gitignore` so it is never committed to source control).*

**1. Plan (Dry Run):**
It is highly recommended to view the deployment plan before creating resources.

    terraform plan -var-file="secrets.tfvars"

**2. Apply (Deploy):**
Provision the Virtual Network, Storage Account, VM, Automation Account, and extensions.

    terraform apply -var-file="secrets.tfvars"

*(Type `yes` when prompted to confirm the deployment).*

### What happens after deployment?
1. The Windows 11 VM boots up.
2. Terraform's Custom Script Extension pulls all files from the `lab-scripts/` folder via a secure Azure Storage blob.
3. The `setup.ps1` script executes, installs Python, and **silently runs the `.cmd` onboarding script** to connect the VM to your Defender portal.
4. A Windows Scheduled Task is created to run the `simulator.py` orchestrator automatically.
5. The **Azure Automation Account** schedules take over, ensuring the VM stops at 23:00 and starts at 08:00 every weekday to save cloud consumption costs.

---

## Connecting to the Lab VM (RDP)

Once the deployment finishes successfully, Terraform will output a list of variables in your terminal. You can use these to remotely connect to the Windows 11 desktop:

* **IP Address**: Use the value output as `vm_public_ip` (e.g., `203.0.113.5`).
* **Username**: `labadmin`
* **Password**: The exact password you provided in your `secrets.tfvars` file.

**How to connect:**
* **Mac Users:** Install the Microsoft Remote Desktop client via Homebrew (`brew install --cask microsoft-remote-desktop`). Launch the app, click "+ Add PC", paste the IP address, and enter the credentials. Accept the certificate warning to connect.
* **Windows Users:** Open the built-in "Remote Desktop Connection" app, paste the IP address, click "Connect", and enter the credentials.

---

## Destroying the Lab

** Warning:** This will permanently delete all lab infrastructure, including the VM, Virtual Network, Storage Account, and all logs stored locally on the machine. 

When you are done testing your SOC alerts or validating Defender rules, you can cleanly tear down the entire environment to stop all billing.

**Run Destroy:**
*(You must provide the variables to satisfy Terraform's validation, even though they are being destroyed).*

    terraform destroy -var-file="secrets.tfvars"

*(Type `yes` when prompted to confirm the destruction).*