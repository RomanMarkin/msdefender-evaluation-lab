# MS Defender Evaluation Lab in Azure

This directory contains the Terraform code to provision a fully automated Microsoft Defender for Endpoint (MDE) evaluation lab. It deploys a Windows Server VM, configures Azure Automation to handle daily start/stop schedules, and automatically downloads and executes a Python-based threat simulator.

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
Because this deployment creates an **Azure Automation Account with a Managed Identity** and assigns it the `Virtual Machine Contributor` role, your Azure user account must have sufficient privileges to create Role Assignments. 

You need one of the following roles at the Subscription or Resource Group level:
* **Owner**
* **Role Based Access Control Administrator**
* **User Access Administrator**

---

## Step 1: Lab Preparation (One-Time Setup)

**Important:** Before deploying, ensure Microsoft Defender for Cloud is enabled on your subscription. 
1. You can verify this by checking your [Defender for Cloud Environment Settings](https://portal.azure.com/#view/Microsoft_Azure_Security/SecurityMenuBlade/~/EnvironmentSettings) in the Azure Portal. 
2. At the bottom of the pate, you will see a hierarchy of your Management Groups and Subscriptions. Click on the Subscription you are using for this deployment.
3. On the Defender plans page, look for the Servers resource type.
4. Check the Status column:
   - If it says On, you are good to go. The Terraform code will work as-is.
   - If it says Off, you can turn it on.

By default, the `azurerm_virtual_machine_extension` in `main.tf` uses the native Azure Security extension (`MDE.Windows`). 
This seamlessly links the VM to your Defender portal if the subscription is already integrated.

### Reviewing the Simulator
The `simulator.py` script included in this directory contains the attack simulations (EICAR downloads, suspicious registry modifications). 
You can add new attack vectors to this file before deploying. 
Terraform will automatically upload your latest version to an Azure Storage Account and map it to the VM during provisioning.

---

## Step 2: Initialize Terraform

Before running any deployments, you must initialize the working directory. This downloads the necessary AzureRM provider plugins.

    terraform init

---

## 🚀 Lab Deployment

Deploying the lab is done via standard Terraform commands. We need to pass the sensitive administrator password during the apply step.

**1. Plan (Dry Run):**
It is highly recommended to view the deployment plan before creating resources.

    terraform plan \
    -var="admin_password=ComplexPassword123!"

**2. Apply (Deploy):**
Provision the Virtual Network, Storage Account, VM, Automation Account, and extensions.

    terraform apply \
    -var="admin_password=ComplexPassword123!"

*(Type `yes` when prompted to confirm the deployment).*

### 🛠 What happens after deployment?
1. The VM boots up and installs Python via a Custom Script Extension.
2. The VM pulls `simulator.py` from the dynamically created Azure Storage blob.
3. A Windows Scheduled Task is created to run the Python script automatically.
4. The **Azure Automation Account** schedules take over, ensuring the VM stops at 19:00 and starts at 08:00 daily to save cloud consumption costs.

---

## 🧨 Destroying the Lab

**⚠️ Warning:** This will permanently delete all lab infrastructure, including the VM, Virtual Network, Storage Account, and all logs stored locally on the machine. 

When you are done testing your SOC alerts or validating Defender rules, you can cleanly tear down the entire environment to stop all billing.

**Run Destroy:**
*(You must provide the variables to satisfy Terraform's validation, even though they are being destroyed).*

    terraform destroy \
    -var="admin_password=ComplexPassword123!"

*(Type `yes` when prompted to confirm the destruction).*