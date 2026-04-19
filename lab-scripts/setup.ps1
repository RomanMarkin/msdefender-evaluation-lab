$ErrorActionPreference = "Stop"

Write-Output "Starting MDE Lab Setup..."

# 1. Create a permanent directory for the lab scripts
$LabDir = "C:\LabScripts"
if (-not (Test-Path $LabDir)) {
    New-Item -ItemType Directory -Path $LabDir | Out-Null
}

# 2. Copy downloaded scripts to the permanent directory
Write-Output "Copying lab files to $LabDir..."
Copy-Item -Path ".\*.*" -Destination $LabDir -Force

# 3. Microsoft Defender for Endpoint Onboarding
Write-Output "Starting Microsoft Defender for Endpoint onboarding..."

$onboardingScript = Get-ChildItem -Path ".\*OnboardingScript*.cmd" -ErrorAction SilentlyContinue

if ($onboardingScript) {
    Write-Output "Found onboarding script: $($onboardingScript.Name). Executing..."

    # Run the MS Defender onboarding batch script and capture the exit code
    $process = Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$($onboardingScript.FullName)`"" -Wait -NoNewWindow -PassThru

    if ($process.ExitCode -ne 0) {
        Throw "CRITICAL ERROR: Onboarding script failed with exit code $($process.ExitCode)."
    }
    Write-Output "MDE Onboarding complete! Sensor is now active."
} else {
    Throw "CRITICAL ERROR: MDE Onboarding script not found! You must place the .cmd file in the lab-scripts folder."
}

# 4. Download and Install Python (ARM64)
$PythonInstaller = "python_installer.exe"
$PythonUrl = "https://www.python.org/ftp/python/3.11.5/python-3.11.5-arm64.exe"

Write-Output "Downloading Python from $PythonUrl..."
Invoke-WebRequest -Uri $PythonUrl -OutFile $PythonInstaller

Write-Output "Installing Python silently..."
$InstallArgs = "/quiet InstallAllUsers=1 PrependPath=1"
Start-Process -FilePath ".\$PythonInstaller" -ArgumentList $InstallArgs -Wait -NoNewWindow

# 5. Set up the Scheduled Task to run the simulator
$TaskName = "RunMDESimulator"
$SimulatorPath = "$LabDir\simulator.py"
$PythonPath = "C:\Program Files\Python311-arm64\python.exe"

Write-Output "Configuring Scheduled Task: $TaskName to run $SimulatorPath"

$Action = New-ScheduledTaskAction -Execute $PythonPath -Argument $SimulatorPath
$Trigger = New-ScheduledTaskTrigger -AtStartup
$Principal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Principal $Principal -Force

# 6. Start the task immediately for the first run
Write-Output "Starting the threat simulator..."
Start-ScheduledTask -TaskName $TaskName

Write-Output "Lab Setup Complete!"