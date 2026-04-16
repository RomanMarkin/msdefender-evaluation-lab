$ErrorActionPreference = "Stop"

Write-Output "Starting MDE Lab Setup..."

# 1. Create a permanent directory for the lab scripts
$LabDir = "C:\LabScripts"
if (-not (Test-Path $LabDir)) {
    New-Item -ItemType Directory -Path $LabDir | Out-Null
    Write-Output "Created directory: $LabDir"
}

# 2. Copy downloaded scripts to the permanent directory
# Azure Custom Script Extension downloads files to its own temporary working directory.
# This copies all Python files from that temp folder to C:\LabScripts.
Write-Output "Copying Python scripts to $LabDir..."
Copy-Item -Path ".\*.py" -Destination $LabDir -Force

# 3. Download and Install Python
$PythonInstaller = "python_installer.exe"
$PythonUrl = "https://www.python.org/ftp/python/3.11.5/python-3.11.5-amd64.exe"

Write-Output "Downloading Python from $PythonUrl..."
Invoke-WebRequest -Uri $PythonUrl -OutFile $PythonInstaller

Write-Output "Installing Python silently..."
$InstallArgs = "/quiet InstallAllUsers=1 PrependPath=1"
Start-Process -FilePath ".\$PythonInstaller" -ArgumentList $InstallArgs -Wait -NoNewWindow

# 4. Set up the Scheduled Task to run the simulator
# This ensures the script runs as SYSTEM every time the VM starts (via Azure Automation).
$TaskName = "RunMDESimulator"
$SimulatorPath = "$LabDir\simulator.py"

Write-Output "Configuring Scheduled Task: $TaskName to run $SimulatorPath"

$Action = New-ScheduledTaskAction -Execute "python" -Argument $SimulatorPath
$Trigger = New-ScheduledTaskTrigger -AtStartup
$Principal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Principal $Principal -Force

# 5. Start the task immediately for the first run
Write-Output "Starting the Scheduled Task for the first run..."
Start-ScheduledTask -TaskName $TaskName

Write-Output "Lab Setup Complete!"