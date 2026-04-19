import subprocess
from incident_base import IncidentGenerator

class RegistryPersistence(IncidentGenerator):
    @property
    def name(self) -> str:
        return "HKLM Registry Persistence"

    def generate(self) -> bool:
        ps_command = (
            "New-ItemProperty -Path 'HKLM:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' "
            "-Name 'FakeUpdater' -Value 'C:\\Windows\\System32\\cmd.exe /c echo update' -Force"
        )
        try:
            subprocess.run(["powershell", "-Command", ps_command], capture_output=True, text=True, check=True)
            return True
        except subprocess.CalledProcessError as e:
            return False