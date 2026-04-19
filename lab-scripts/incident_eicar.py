import subprocess
from incident_base import IncidentGenerator

class EicarDownload(IncidentGenerator):
    @property
    def name(self) -> str:
        return "EICAR Antivirus Download"

    def generate(self) -> bool:
        ps_command = (
            "Write-Output 'X5O!P%@AP[4\\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' "
            "| Out-File -FilePath C:\\Temp\\eicar.txt -Encoding ascii -Force"
        )
        try:
            # We use check=True so it raises an exception if the PowerShell command fails
            subprocess.run(["powershell", "-Command", ps_command], capture_output=True, text=True, check=True)
            return True
        except subprocess.CalledProcessError as e:
            return False